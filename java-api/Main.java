import com.sun.net.httpserver.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
public class Main {
 static void send(HttpExchange x,int code,String body)throws Exception{byte[] b=body.getBytes(StandardCharsets.UTF_8);x.getResponseHeaders().set("Content-Type","application/json; charset=utf-8");x.sendResponseHeaders(code,b.length);x.getResponseBody().write(b);x.close();}
 public static void main(String[] a)throws Exception{
  HttpServer s=HttpServer.create(new InetSocketAddress("0.0.0.0",8084),0);
  s.createContext("/health",x->{try{send(x,200,"{\"status\":\"ok\",\"runtime\":\"Java\",\"version\":\""+System.getProperty("java.version")+"\"}");}catch(Exception e){e.printStackTrace();}});
  s.createContext("/process",x->{try{String p=new String(x.getRequestBody().readAllBytes(),StandardCharsets.UTF_8).replace("\\","\\\\").replace("\"","\\\"");String b="{\"status\":\"processed\",\"runtime\":\"Java\",\"version\":\""+System.getProperty("java.version")+"\",\"hostname\":\""+System.getenv().getOrDefault("HOSTNAME","unknown")+"\",\"receivedRaw\":\""+p+"\",\"processedAt\":\""+Instant.now()+"\"}";send(x,200,b);}catch(Exception e){try{send(x,500,"{\"error\":\"internal error\"}");}catch(Exception ignored){}}});
  s.start();System.out.println("Java API on 8084");
 }
}
