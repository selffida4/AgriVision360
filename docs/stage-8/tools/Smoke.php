<?php

// A single local SMTP conversation for an isolated recovery test. No token goes to disk.
if (PHP_SAPI !== 'cli' || getenv('DB_DATABASE') !== 'agrivision360_evaluation') exit(2);
$url = getenv('APP_URL');
$host = parse_url($url, PHP_URL_HOST);
if (!str_starts_with($url, 'https://192.168.') && !str_starts_with($url,'https://10.') && !preg_match('~^https://172\.(1[6-9]|2\d|3[01])\.~', $url)) exit(2);
$ca = dirname(getenv('LARAVEL_STORAGE_PATH')).'/tls/ca.pem';
function callApi(string $route, int $expected, ?array $post=null, ?string $token=null) {
    global $url,$ca;
    $handle=curl_init("$url/api/v1/$route");
    $headers=['Accept: application/json','Content-Type: application/json'];
    if ($token) $headers[]='Authorization: Bearer '.$token;
    curl_setopt_array($handle,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_CAINFO=>$ca,CURLOPT_TIMEOUT=>15,
        CURLOPT_PROXY=>'',CURLOPT_HTTPHEADER=>$headers]);
    if ($post!==null) curl_setopt($handle,CURLOPT_POSTFIELDS,json_encode($post,JSON_THROW_ON_ERROR));
    $response=curl_exec($handle);
    $code=curl_getinfo($handle,CURLINFO_RESPONSE_CODE);
    if ($code!==$expected) throw new RuntimeException("$route HTTP $code ".curl_error($handle));
    $data=json_decode($response,true,512,JSON_THROW_ON_ERROR);
    echo "$route HTTP $code\n";
    return $data['data']??null;
}
if (($argv[1]??null)==='smtp') {
    $server=stream_socket_server('tcp://127.0.0.1:19258');
    if (!$server) exit(2);
    echo "READY\n";
    $conn=stream_socket_accept($server,20);
    if (!$conn) exit(2);
    stream_set_timeout($conn,8);
    fwrite($conn,"220 localhost ESMTP\r\n");
    $body='';
    while (($line=fgets($conn))!==false) {
        $verb=strtoupper(substr($line,0,4));
        if ($verb==='QUIT') { fwrite($conn,"221 closing\r\n"); break; }
        if ($verb==='DATA') {
            fwrite($conn,"354 send message\r\n");
            while (($line=fgets($conn))!==false && $line!==".\r\n") $body.=$line;
        }
        fwrite($conn,"250 OK\r\n");
    }
    fclose($conn);
    if (!preg_match('~'.preg_quote($url,'~').'/password/reset#([a-zA-Z0-9]{64})~',quoted_printable_decode($body),$match)) exit(3);
    fwrite(STDOUT,$match[1]);
    exit;
}
if (($argv[1]??null)==='reminders') {
    $token=callApi('auth/login',200,['identifier'=>'device-farmer@example.test','password'=>trim(fgets(STDIN))])['token'];
    $zone=['offset_minutes'=>300];
    $path='activities';
    $tomorrow=(new DateTimeImmutable('tomorrow',new DateTimeZone('Asia/Karachi')))->format('Y-m-d');
    $today=(new DateTimeImmutable('today',new DateTimeZone('Asia/Karachi')))->format('Y-m-d');
    if (($argv[2]??null)==='plan') {
        $c=callApi('dashboard/cycles',200,null,$token)[0];
        $base="farms/{$c['farm_id']}/fields/{$c['field_id']}/cycles/{$c['cycle_id']}/activities";
        foreach ([$today,$tomorrow] as $date) {
            $r=callApi($base,201,$zone+['type'=>'planting','planned_date'=>$date,'description'=>'Device QA'],$token);
            echo "Activity ".$r['id']." $date\n";
        }
    } else {
        $op=$argv[2];
        if (!in_array($op,['complete','cancel','postpone'],true)) exit(2);
        $id=(int)$argv[3];
        $r=callApi("activities/$id?offset_minutes=300",200,null,$token);
        if ($r['description']!=='Device QA') exit(2);
        $body=$zone+['version'=>$r['version']];
        if ($op==='postpone') $body['planned_date']=(new DateTimeImmutable($tomorrow))->modify('+1 day')->format('Y-m-d');
        callApi("activities/$id/$op",200,$body,$token);
    }
    callApi('auth/logout',200,[],$token);
    exit;
}
if (($argv[1]??null)==='photo') {
    $token=callApi('auth/login',200,['identifier'=>'device-service_provider@example.test','password'=>trim(fgets(STDIN))])['token'];
    $draft=callApi('marketplace/provider-listings',201,['category'=>'machinery_sales','billing_unit'=>'per_item',
        'title'=>'Private file restore QA','location'=>'Test','availability'=>'Test','price_pkr'=>'120.75'],$token);
    $file=tmpfile();
    fwrite($file,base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jKJkAAAAASUVORK5CYII='));
    $handle=curl_init("$url/api/v1/marketplace/listings/".$draft['id'].'/images');
    curl_setopt_array($handle,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_CAINFO=>$ca,CURLOPT_TIMEOUT=>15,
        CURLOPT_PROXY=>'',CURLOPT_HTTPHEADER=>['Accept: application/json','Authorization: Bearer '.$token],
        CURLOPT_POSTFIELDS=>['image'=>new CURLFile(stream_get_meta_data($file)['uri'],'image/png','test.png'),
            'upload_key'=>bin2hex(random_bytes(4)).'-0000-4000-8000-'.bin2hex(random_bytes(6))]]);
    curl_exec($handle);
    if (curl_getinfo($handle,CURLINFO_RESPONSE_CODE)!==201) throw new RuntimeException('Image upload failed');
    echo "Private image HTTP 201\n";
    callApi('auth/logout',200,[],$token);
    exit;
}
$categories=callApi('service-categories',200);
callApi('knowledge/articles',401);
foreach (['service_provider'=>'ur','farmer'=>'en'] as $role=>$language) {
    $password=bin2hex(random_bytes(18));
    $phone='03'.random_int(100000000,999999999);
    $email="fixture$phone@example.test";
    $profile=['name'=>'Isolated QA','role'=>$role,'phone'=>$phone,'email'=>$email,'password'=>$password,
        'password_confirmation'=>$password,'preferred_language'=>$language,'district_or_service_area'=>'Evaluation'];
    if ($role==='service_provider') $profile['service_categories']=[$categories[0]];
    callApi('auth/register',201,$profile);
    $token=callApi('auth/login',200,['identifier'=>$phone,'password'=>$password])['token'];
    $me=callApi('me',200,null,$token);
    if ($me['role']!==$role || $me['preferred_language']!==$language) throw new RuntimeException('Wrong account');
    callApi('marketplace/listings',200,null,$token);
    callApi('knowledge/articles?language='.$language,200,null,$token);
    if ($role==='service_provider') {
        callApi('auth/logout',200,[],$token);
        callApi('me',401,null,$token);
    }
}
$proc=proc_open([PHP_BINARY,__FILE__,'smtp'],[1=>['pipe','w']],$pipes);
if (trim(fgets($pipes[1]))!=='READY') throw new RuntimeException('Check SMTP port');
callApi('auth/password/recovery',200,['email'=>$email]);
$reset=stream_get_contents($pipes[1]);
if (proc_close($proc)!==0 || strlen($reset)!==64) throw new RuntimeException('Recovery message not received');
$password=bin2hex(random_bytes(18));
$payload=['token'=>$reset,'password'=>$password,'password_confirmation'=>$password];
callApi('auth/password/reset',200,$payload);
callApi('auth/password/reset',422,$payload);
callApi('me',401,null,$token);
$token=callApi('auth/login',200,['identifier'=>$email,'password'=>$password])['token'];
callApi('auth/logout',200,[],$token);
echo "PASS local TLS, both roles, recovery via isolated SMTP, single-use and revocation\n";
