package org.murlan.live.protocol.config;

import com.fasterxml.jackson.databind.annotation.JsonDeserialize;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.ToString;

@Getter
@Setter
@AllArgsConstructor
@NoArgsConstructor
@ToString
public class ProtocolConfig {
    private String protocol_version;
    private String protocol_name;
    private String protocol_host;
    private int protocol_port;
    private String protocol_delimiter;
    private String protocol_list_delimiter;
    private String protocol_um_server_host;
    private String mulive_gameserver_secret_header;
    private String mulive_gameserver_secret_header_val;
    @JsonDeserialize(using = DurationMillisDeserializer.class)
    private long mulive_nginx_proxy_read_timeout;
    @JsonDeserialize(using = DurationMillisDeserializer.class)
    private long mulive_heartbeat_interval;
}