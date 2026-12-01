import 'dart:convert'; import 'dart:io';
import 'cast_v2_models.dart'; import 'dlna_discovery.dart'; import 'tv_session.dart';
class DlnaSession implements TvSession {
 DlnaSession(this.device,this.endpoint,{HttpClient? client,this.timeout=const Duration(seconds:4)}):_client=client??HttpClient();
 @override final TvDevice device; final DlnaEndpoint endpoint; final HttpClient _client; final Duration timeout; Uri? _control;
 @override TvProtocol get protocol=>TvProtocol.dlna;
 @override Set<TvCapability> get capabilities=>{TvCapability.play,TvCapability.pause,TvCapability.stop,TvCapability.seek};
 @override Future<TvResult<void>> connect() async {try{final q=await _client.getUrl(endpoint.location).timeout(timeout);final r=await q.close().timeout(timeout);final body=await utf8.decoder.bind(r).join().timeout(timeout);final m=RegExp(r'<controlURL>([^<]+)</controlURL>',caseSensitive:false).firstMatch(body);if(m==null)return const TvResult.failure(TvError('description','AVTransport control URL missing'));_control=endpoint.location.resolve(m.group(1)!.trim());return const TvResult.success(null);}on Object catch(e){return TvResult.failure(TvError('connect','DLNA connect failed',cause:e));}}
 Future<TvResult<void>> _soap(String action,String args) async {final u=_control;if(u==null)return const TvResult.failure(TvError('not_connected','Connect first'));try{final q=await _client.postUrl(u).timeout(timeout);q.headers.set('Content-Type','text/xml; charset="utf-8"');q.headers.set('SOAPACTION','"urn:schemas-upnp-org:service:AVTransport:1#$action"');q.write('<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><u:$action xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">$args</u:$action></s:Body></s:Envelope>');final r=await q.close().timeout(timeout);await r.drain<void>().timeout(timeout);return r.statusCode<400?const TvResult.success(null):TvResult.failure(TvError('http','SOAP status ${r.statusCode}'));}on Object catch(e){return TvResult.failure(TvError('soap','SOAP failed',cause:e));}}
 @override Future<TvResult<void>> play()=>_soap('Play','<InstanceID>0</InstanceID><Speed>1</Speed>');
 @override Future<TvResult<void>> pause()=>_soap('Pause','<InstanceID>0</InstanceID>');
 @override Future<TvResult<void>> stop()=>_soap('Stop','<InstanceID>0</InstanceID>');
 @override Future<TvResult<void>> seek(Duration d)=>_soap('Seek','<InstanceID>0</InstanceID><Unit>REL_TIME</Unit><Target>${DlnaTime.format(d)}</Target>');
 @override Future<TvResult<void>> setVolume(double v)async=>const TvResult.failure(TvError('unsupported','RenderingControl not yet discovered'));
 @override Future<TvResult<void>> setMuted(bool v)async=>const TvResult.failure(TvError('unsupported','RenderingControl not yet discovered'));
 @override Future<TvResult<TvPosition>> getPosition()async=>const TvResult.failure(TvError('unsupported','Position parser not implemented'));
 @override Future<void> dispose()async=>_client.close(force:true);
}
class DlnaTime {static String format(Duration d)=>'${d.inHours.toString().padLeft(2,'0')}:${(d.inMinutes%60).toString().padLeft(2,'0')}:${(d.inSeconds%60).toString().padLeft(2,'0')}';}
