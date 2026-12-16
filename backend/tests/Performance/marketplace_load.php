<?php

// Standalone workstation harness. Never run against an application schema.
// Usage and the server topology are documented in docs/stage-4/verification/api-load.md.
declare(strict_types=1);

$schema = getenv('AV_LOAD_SCHEMA') ?: '';
if (!preg_match('/^agrivision360_perf_[0-9]{14}$/D', $schema)) {
    throw new RuntimeException('Supply a unique disposable AV_LOAD_SCHEMA.');
}
$port = (int) (getenv('DB_PORT') ?: 33319);
$source = $port === 33328 ? 'agrivision360_stage8_test' : 'agrivision360_stage3_test';
$db = new PDO("mysql:host=127.0.0.1;port=$port;charset=utf8mb4", 'root', getenv('DB_PASSWORD') ?: '', [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
]);
if (($argv[1] ?? '') === 'seed') {
    // CREATE without IF NOT EXISTS ensures we never reuse or modify existing records.
    $db->exec("CREATE DATABASE `$schema` CHARACTER SET utf8mb4");
    $db->exec("USE `$schema`");
    $db->exec('SET FOREIGN_KEY_CHECKS=0');
    try {
        foreach ($db->query("SHOW TABLES FROM $source")->fetchAll(PDO::FETCH_COLUMN) as $table) {
            if (!preg_match('/^[a-z_0-9]+$/D', $table)) {
                throw new RuntimeException('Unexpected table identifier.');
            }
            $ddl = $db->query("SHOW CREATE TABLE $source.`$table`")->fetch(PDO::FETCH_NUM)[1];
            $db->exec($ddl);
        }
    } finally {
        $db->exec('SET FOREIGN_KEY_CHECKS=1');
    }
    $db->beginTransaction();
    $db->exec('CREATE TEMPORARY TABLE seq (n INT PRIMARY KEY)');
    for ($start=1; $start<=10000; $start+=500) {
        $db->exec('INSERT INTO seq VALUES '.implode(',',array_map(fn($n)=>"($n)",range($start,$start+499))));
    }
    $hash = password_hash(bin2hex(random_bytes(32)), PASSWORD_BCRYPT);
    $db->prepare("INSERT INTO users (id,name,phone,role,password) SELECT n,CONCAT('QA ',n),CONCAT('+92300',LPAD(n,7,'0')),IF(n<=100,'farmer','service_provider'),? FROM seq WHERE n<=200")->execute([$hash]);
    $db->exec("INSERT INTO farms (id,user_id,name,location) SELECT n,n,CONCAT('Farm ',n),'Review' FROM seq WHERE n<=100");
    $db->exec("INSERT INTO fields (id,farm_id,name,location,area,area_unit) SELECT n,n,'East field','Review','2.5','acre' FROM seq WHERE n<=100");
    $db->exec("INSERT INTO crop_cycles (id,field_id,crop,season,sowing_date,budget_pkr) SELECT n,n,'Maize','Kharif','2026-05-01',30000 FROM seq WHERE n<=100");
    $db->exec("INSERT INTO harvests (id,crop_cycle_id,harvest_date,quantity,unit,quantity_kg,submission_key,submission_hash) SELECT n,MOD(n-1,100)+1,'2026-12-09','100','kg',100,CONCAT('harvest-',n),SHA2(n,256) FROM seq WHERE n<=500");
    $db->exec("INSERT INTO listings (id,user_id,harvest_id,category,title,location,status,advertised_quantity,quantity_unit,price_pkr,billing_unit,first_activated_at,expires_at) SELECT n,IF(n<=500,MOD(n-1,100)+1,MOD(n-1,100)+101),IF(n<=500,n,NULL),IF(n<=500,'crop','labour'),IF(n<=500,'Maize','Harvest labour'),'Review','active',IF(n<=500,'80',NULL),IF(n<=500,'kg',NULL),125.50,IF(n<=500,'per_kg','per_hour'),UTC_TIMESTAMP(),UTC_TIMESTAMP()+INTERVAL 30 DAY FROM seq WHERE n<=1000");
    $db->exec("INSERT INTO expenses (crop_cycle_id,amount_pkr,expense_date,category,phase,status,submission_key,submission_hash) SELECT MOD(n-1,100)+1,100+MOD(n,901),'2026-12-09','seeds','cultivation',IF(MOD(FLOOR((n-1)/100),5)=0,'estimated','actual'),CONCAT('expense-',n),SHA2(n,256) FROM seq");
    if ($port === 33328) {
        $db->exec("INSERT INTO listing_categories SELECT * FROM agrivision360_stage8_test.listing_categories WHERE legacy_key IS NOT NULL");
        $db->exec("UPDATE listings l JOIN listing_categories c ON l.category=c.legacy_key SET l.listing_category_id=c.id");
    }
    $db->commit();
    echo "Seeded ".implode('/',array_map(fn($t)=>$db->query("SELECT COUNT(*) FROM $t")->fetchColumn(),['users','listings','expenses']))." users/listings/expenses.\n";
    exit;
}
if (($argv[1] ?? '') !== 'run') {
    throw new RuntimeException('Use seed or run.');
}
$db->exec("USE `$schema`");
$clients=[];
$tokenIds=[];
$issue=$db->prepare("INSERT INTO personal_access_tokens (tokenable_type,tokenable_id,name,token,abilities,expires_at,created_at,updated_at) VALUES (?,?, 'local load test',?, '[\"*\"]', UTC_TIMESTAMP()+INTERVAL 15 MINUTE, UTC_TIMESTAMP(),UTC_TIMESTAMP())");
$times=[];$failures=[];$warmup=[];$statuses=[];
try {
    for($i=0;$i<50;$i++){
        $uid=$i<25?$i+1:$i+76;
        $secret=bin2hex(random_bytes(32));
        $issue->execute(['App\\Models\\User',$uid,hash('sha256',$secret)]);
        $tokenId=$db->lastInsertId();$tokenIds[]=(int)$tokenId;
        $clients[]=['uid'=>$uid,'token'=>$tokenId.'|'.$secret];
    }
    $start=0;
    for($round=-1;$round<9;$round++){
        if($round===0)$start=hrtime(true);
        $multi=curl_multi_init();$handles=[];
        foreach($clients as $i=>$client){
            $id=$client['uid'];$farmer=$id<=100;
            $routes=[
                'profile'=>'/me',
                'discovery'=>'/marketplace/listings',
                'detail'=>'/marketplace/listings/'.($farmer?501+$i:$i),
                $farmer?'expenses':'saved'=>$farmer?"/farms/$id/fields/$id/cycles/$id/expenses":'/marketplace/listings?saved=1',
                'available'=>'/marketplace/listings?available_only=1',
                $farmer?'search':'submit_offer'=>$farmer?'/marketplace/listings?location=Review&q=labour':"/marketplace/listings/$i/offers",
                'notifications'=>'/marketplace/notifications',
                'mine'=>'/marketplace/listings?mine=1',
                $farmer?'harvest':'offers'=>$farmer?"/farms/$id/fields/$id/cycles/$id/harvests":'/marketplace/offers',
            ];
            $index=$round<0?0:($i+$round)%count($routes);
            $key=array_keys($routes)[$index];
            $port=18340+($i%4);
            $ch=curl_init("http://127.0.0.1:$port/api/v1".$routes[$key]);
            curl_setopt_array($ch,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>60,CURLOPT_HTTPHEADER=>['Accept: application/json','Authorization: Bearer '.$client['token']]]);
            if($key==='submit_offer'){
                curl_setopt_array($ch,[
                    CURLOPT_HTTPHEADER=>['Accept: application/json','Authorization: Bearer '.$client['token'],'Content-Type: application/json'],
                    CURLOPT_POSTFIELDS=>json_encode(['quantity'=>'1','unit'=>'kg','price_pkr'=>'125.50','price_basis'=>'per_kg',
                        'valid_minutes'=>60,'submission_key'=>bin2hex(random_bytes(4)).'-0000-4000-8000-'.bin2hex(random_bytes(6))]),
                ]);
            }
            curl_multi_add_handle($multi,$ch);$handles[]=[$key,$ch];
        }
        do {
            $code=curl_multi_exec($multi,$running);
            if($code!==CURLM_OK)throw new RuntimeException(curl_multi_strerror($code));
            if($running && curl_multi_select($multi,0.2)===-1)usleep(1000);
        } while($running);
        foreach($handles as [$key,$ch]){
            $status=curl_getinfo($ch,CURLINFO_RESPONSE_CODE);
            $result=json_decode(curl_multi_getcontent($ch),true);
            $ms=curl_getinfo($ch,CURLINFO_TOTAL_TIME)*1000;
            if($status!==($key==='submit_offer'?201:200) || !is_array($result) || !array_key_exists('data',$result))$failures[]=['round'=>$round,'route'=>$key,'status'=>$status];
            if($round<0){$warmup[]=$ms;}else{$times[$key][]=$ms;$statuses[$status]=($statuses[$status]??0)+1;}
            curl_multi_remove_handle($multi,$ch);
        }
        curl_multi_close($multi);
    }
    $elapsed=(hrtime(true)-$start)/1e9;
    $stats=function(array $v):array{
        sort($v,SORT_NUMERIC);$n=count($v);
        return ['n'=>$n,'p50_ms'=>round($v[(int)ceil(.5*$n)-1],1),'p95_ms'=>round($v[(int)ceil(.95*$n)-1],1),'max_ms'=>round(max($v),1)];
    };
    echo json_encode(['schema'=>$schema,'clients'=>50,'workers'=>4,'warmup'=>$stats($warmup),'measured'=>$stats(array_merge(...array_values($times))),'by_route'=>array_map($stats,$times),'elapsed_seconds'=>round($elapsed,2),'http_statuses'=>$statuses,'failures'=>$failures],JSON_PRETTY_PRINT)."\n";
} finally {
    if($tokenIds)$db->exec('DELETE FROM personal_access_tokens WHERE id IN ('.implode(',',$tokenIds).')');
}
exit($failures?1:0);
