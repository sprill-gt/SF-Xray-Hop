def uuid: type == "string" and test("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$");
def clean: type == "string" and (test("[\\x00-\\x1f\\x7f]")|not);
def display_name: type=="string" and length>0 and length<=80 and utf8bytelength<=240 and
  (test("[\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}]")|not);
def node_role: if .nextHop!=null then "entry" else (.presentation.role // "standalone") end;
def core_track: .core.track // "latest";
def downstream_name: .presentation.downstreamName // "下游节点";
# An explicit predicate, shared by import and persistent-state validation.
def valid_profile:
  type=="object" and (.address|clean and length>0) and
  (.port|type=="number" and floor==. and .>=1 and .<=65535) and (.id|uuid) and
  (.encryption|clean and length>40 and .!="none") and .flow=="xtls-rprx-vision" and
  .network=="xhttp" and .security=="reality" and
  (.serverName|clean and length>0) and (.fingerprint=="chrome" or .fingerprint=="firefox" or .fingerprint=="safari") and
  (.password|test("^[A-Za-z0-9_-]{43}$")) and
  (.shortId|test("^([0-9a-fA-F]{2}){0,8}$")) and
  (.path|clean and startswith("/")) and .mode=="auto" and (.remark|clean);
def public_profile($s; $which):
  {address:$s.node.address,port:$s.node.port,id:$s.identities[$which].id,
   encryption:$s.encryption.encryption,flow:"xtls-rprx-vision",network:"xhttp",security:"reality",
   serverName:$s.reality.serverName,password:$s.reality.password,shortId:$s.reality.shortId,
   fingerprint:$s.fingerprint,path:$s.xhttp.path,mode:"auto",
   remark:(if $which=="direct" then "直连 | "+$s.node.name
     elif ($s|node_role)=="entry" then "链式 | "+$s.node.name+"→"+($s|downstream_name)
     else "对接 | "+$s.node.name end)}
   + (if $which=="direct" and $s.directListener!=null then
        {port:$s.directListener.port,serverName:$s.directListener.serverName} else {} end);
def valid_presentation:
  (.presentation|type=="object") and
  (if .nextHop!=null then .presentation.role=="entry" else
    (.presentation.role=="standalone" or .presentation.role=="exit") end) and
  (.presentation.downstreamName==null or (.presentation.downstreamName|display_name)) and
  (.nextHop==null or (.presentation.downstreamName|display_name)) and
  (.presentation.entry==null or (.presentation.entry|
    .source=="user" and (.address|clean and length>0) and (.name==null or (.name|display_name))));
def relay_identities: [.identities.relay] + (.extraRelays // []);
def valid_identities:
  .identities.direct.email=="sf-xray-hop-direct" and .identities.relay.email=="sf-xray-hop-relay" and
  ((has("extraRelays")|not) or (.extraRelays|type=="array" and all(.[];
    type=="object" and keys==["email","id"] and (.id|uuid) and
    (.email|clean and test("^sf-xray-hop-relay-[A-Za-z0-9_-]+$"))))) and
  (([.identities.direct]+relay_identities) as $users |
    ($users|unique_by(.email|ascii_downcase)|length)==($users|length) and
    ($users|unique_by(.id|ascii_downcase)|length)==($users|length));
def valid_state:
  ((has("privateGuard")|not) or .privateGuard==true) and
  . as $s | (.schemaVersion==1 or ((.schemaVersion==2 or .schemaVersion==3) and valid_presentation)) and (.node.name|display_name) and
  (if .schemaVersion==3 then
     (.directListener.port != .node.port and (.directListener.serverName|type=="string" and length>0))
   else .directListener==null end) and
  (.node.id|uuid) and (.encryption.rtt=="0" or .encryption.rtt=="1") and
  .encryption.authentication=="ML-KEM-768" and
  (.encryption.decryption|clean and length>40) and (.encryption.generatorDecryption|clean and length>40) and
  (.reality.privateKey|test("^[A-Za-z0-9_-]{43}$")) and (.reality.target|clean and length>0) and
  valid_identities and
  (.core.id|test("^v[0-9]+\\.[0-9]+\\.[0-9]+-[a-f0-9]{16}$")) and
  (.core.version|test("^[0-9]+\\.[0-9]+\\.[0-9]+$")) and
  (.core.channel=="pre" or .core.channel=="stable" or .core.channel=="pinned") and
  (.core.track==null or .core.track=="latest" or .core.track=="stable") and
  (public_profile($s;"direct")|valid_profile) and (public_profile($s;"relay")|valid_profile) and
  (.nextHop==null or (.nextHop|valid_profile));
def outbound($p; $tag):
  {tag:$tag,protocol:"vless",settings:{address:$p.address,port:$p.port,id:$p.id,encryption:$p.encryption,flow:$p.flow},
   streamSettings:{network:"xhttp",security:"reality",realitySettings:{serverName:$p.serverName,fingerprint:$p.fingerprint,password:$p.password,shortId:$p.shortId},
    xhttpSettings:{path:$p.path,mode:$p.mode}}};
# The first rule handles IP literals before chaining. Freedom also checks DNS results at the exit.
def guard_private_destinations:
  ["0.0.0.0/8","10.0.0.0/8","100.64.0.0/10","127.0.0.0/8","169.254.0.0/16",
   "172.16.0.0/12","192.168.0.0/16","198.18.0.0/15","224.0.0.0/4","240.0.0.0/4",
   "::/128","::1/128","fc00::/7","fe80::/10","fec0::/10","ff00::/8",
   "64:ff9b::a00:0/104","64:ff9b::6440:0/106","64:ff9b::7f00:0/104",
   "64:ff9b::a9fe:0/112","64:ff9b::ac10:0/108","64:ff9b::c0a8:0/112"] as $deny |
  .routing.rules = ([{type:"field",ip:$deny,outboundTag:"reject"}]+.routing.rules) |
  (.outbounds[] | select(.tag=="direct-freedom" and .protocol=="freedom")).settings.finalRules =
    [{action:"block",ip:$deny}];
def server_config($s):
  ($s|relay_identities) as $relays |
  {log:{access:"none",loglevel:"warning"},
   inbounds:[{tag:"sf-xray-hop-in",listen:"::",port:$s.node.port,protocol:"vless",
    settings:{clients:([$s.identities.direct]+$relays)|map(.+{flow:"xtls-rprx-vision"}),decryption:$s.encryption.decryption},
    streamSettings:{network:"xhttp",security:"reality",xhttpSettings:$s.xhttp,
     realitySettings:{show:false,target:$s.reality.target,serverNames:[$s.reality.serverName],privateKey:$s.reality.privateKey,shortIds:[$s.reality.shortId]}}}],
   outbounds:([{tag:"reject",protocol:"blackhole"},{tag:"direct-freedom",protocol:"freedom"}]+if $s.nextHop==null then [] else [outbound($s.nextHop;"sf-xray-hop-next-hop")] end),
   routing:{domainStrategy:"AsIs",rules:[
    {type:"field",inboundTag:["sf-xray-hop-in"],user:["sf-xray-hop-direct"],outboundTag:"direct-freedom"},
    {type:"field",inboundTag:["sf-xray-hop-in"],user:($relays|map(.email)),outboundTag:(if $s.nextHop==null then "direct-freedom" else "sf-xray-hop-next-hop" end)},
    {type:"field",inboundTag:["sf-xray-hop-in"],outboundTag:"reject"}]}}
  | if $s.directListener==null then . else
      .inbounds += [(.inbounds[0] | .tag="sf-xray-hop-direct-in" | .port=$s.directListener.port |
        .settings.clients=[.settings.clients[0]] |
        .streamSettings.realitySettings += {target:($s.directListener.serverName+":443"),serverNames:[$s.directListener.serverName]})] |
      .inbounds[0].settings.clients |= .[1:] |
      .routing.rules[0].inboundTag=["sf-xray-hop-direct-in"]
    end | if $s.privateGuard==true then guard_private_destinations else . end;
def client_config($p; $port):
  {log:{access:"none",loglevel:"warning"},inbounds:[{tag:"local-http",listen:"127.0.0.1",port:$port,protocol:"http",settings:{}}],
   outbounds:[outbound($p;"proxy")],routing:{rules:[{type:"field",inboundTag:["local-http"],outboundTag:"proxy"}]}};
def exported_client_config($p):
  client_config($p;10809) |
  .inbounds += [{tag:"local-socks",listen:"127.0.0.1",port:10808,protocol:"socks",settings:{auth:"noauth",udp:true}}] |
  .routing.rules[0].inboundTag += ["local-socks"] |
  .outbounds += [{tag:"block",protocol:"blackhole"}] |
  .routing.rules = [{type:"field",network:"udp",port:"443",outboundTag:"block"}] + .routing.rules;
