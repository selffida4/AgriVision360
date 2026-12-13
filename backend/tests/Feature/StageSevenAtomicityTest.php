<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\PortalModeration;
use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\Process\Process;
use Tests\TestCase;

class StageSevenAtomicityTest extends TestCase
{
    public function test_two_independent_mysql_writers_and_audit_rollback(): void
    {
        $this->assertSame('agrivision360_stage7_test',DB::connection()->getDatabaseName());
        $this->assertSame('mysql',DB::connection()->getDriverName());
        $create=fn ($role)=>User::create(['role'=>$role,'name'=>'Stage 7 concurrency fixture','phone'=>'+92'.random_int(1000000000,9999999999),'password'=>bcrypt(Str::random(32)),'account_status'=>'active']);
        $admin=$create(User::ADMIN); $target=$create(User::PROVIDER);
        $id=DB::table('market_reports')->insertGetId(['reporter_id'=>$target->id,'target_id'=>$target->id,'target_type'=>'user','reason'=>'other','created_at'=>now(),'submission_key'=>(string) Str::uuid()]);
        $service=app(PortalModeration::class);
        $stamp=$service->context(DB::table('market_reports')->find($id))['stamp'];
        $workers=[];
        try {
            $fail=true;
            DB::listen(function (QueryExecuted $query) use (&$fail) {
                if ($fail && str_starts_with($query->sql,'insert into ' ) && str_contains($query->sql,'portal_events')) {
                    $fail=false;
                    throw new \RuntimeException('Isolated injected audit failure');
                }
            });
            try {
                $service->decide($admin,$id,'suspend','Rollback test',$stamp);
                $this->fail('Audit failure must abort the transaction');
            } catch (\RuntimeException $error) { $this->assertSame('Isolated injected audit failure',$error->getMessage()); }
            $this->assertTrue($target->fresh()->isActive());
            $this->assertNull(DB::table('market_reports')->find($id)->resolved_at);
            $this->assertEquals(0,DB::table('portal_events')->where('report_id',$id)->count());
            DB::beginTransaction();
            DB::table('market_reports')->where('id',$id)->lockForUpdate()->first();
            for ($i=0;$i<2;$i++) {
                $worker=new Process([PHP_BINARY,base_path('tests/Support/stage7-decision-worker.php'),(string)$admin->id,(string)$id,$stamp],base_path());
                $worker->setTimeout(30); $worker->start(); $workers[]=$worker;
            }
            foreach ($workers as $worker) { $this->assertTrue($worker->waitUntil(fn ($type,$out)=>str_contains($out,'READY'))); }
            DB::commit();
            $outcomes=[];
            foreach ($workers as $worker) {
                $this->assertSame(0,$worker->wait(),$worker->getErrorOutput());
                $outcomes[]=str_contains($worker->getOutput(),'COMMITTED')?'committed':'conflict';
            }
            sort($outcomes); $this->assertSame(['committed','conflict'],$outcomes);
            $this->assertEquals(1,DB::table('portal_events')->where('report_id',$id)->count());
            $this->assertEquals(1,DB::table('market_notifications')->where('recipient_id',$target->id)->count());
        } finally {
            if(DB::transactionLevel()) { DB::rollBack(); }
            foreach($workers as $worker) { if($worker->isRunning()) $worker->stop(); }
            DB::table('market_notifications')->where('recipient_id',$target->id)->delete();
            DB::table('portal_events')->where('report_id',$id)->delete();
            DB::table('market_reports')->where('id',$id)->delete();
            User::whereKey([$admin->id,$target->id])->delete();
        }
    }
}
