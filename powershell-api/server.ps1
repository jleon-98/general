$l=[System.Net.HttpListener]::new()
$l.Prefixes.Add("http://+:8083/")
$l.Start()
Write-Host "PowerShell API listening on 8083"
while($l.IsListening){
 $c=$l.GetContext();$q=$c.Request;$r=$c.Response
 $r.Headers.Add("Content-Type","application/json; charset=utf-8")
 try{
  if($q.HttpMethod -eq "GET" -and $q.Url.AbsolutePath -eq "/health"){
   $b=@{status="ok";runtime="PowerShell";version=$PSVersionTable.PSVersion.ToString();hostname=[Environment]::MachineName}
  }elseif($q.HttpMethod -eq "POST" -and $q.Url.AbsolutePath -eq "/process"){
   $sr=[IO.StreamReader]::new($q.InputStream,$q.ContentEncoding);$raw=$sr.ReadToEnd()
   $p=if($raw){$raw|ConvertFrom-Json -AsHashtable}else{@{}}
   $b=@{status="processed";runtime="PowerShell";version=$PSVersionTable.PSVersion.ToString();hostname=[Environment]::MachineName;received=$p;processedAt=[DateTime]::UtcNow.ToString("o")}
  }else{$r.StatusCode=404;$b=@{error="Not found"}}
  $bytes=[Text.Encoding]::UTF8.GetBytes(($b|ConvertTo-Json -Depth 10 -Compress));$r.ContentLength64=$bytes.Length;$r.OutputStream.Write($bytes,0,$bytes.Length)
 }catch{$r.StatusCode=500;$bytes=[Text.Encoding]::UTF8.GetBytes((@{error=$_.Exception.Message}|ConvertTo-Json -Compress));$r.ContentLength64=$bytes.Length;$r.OutputStream.Write($bytes,0,$bytes.Length)}
 finally{$r.Close()}
}
