
{ secrets }:

{
  net = {
    domain = secrets.net.domain;
    internalDomain = "internal";
    sensei = {
      hostname = "sensei";
      ipv4DNS = "192.168.99.10";
      ipv6DNS = "${secrets.net.ipv6}99::10";
      ipv6 = secrets.net.ipv6;
      ipv6_prefix = "${secrets.net.ipv6}00::/56";
      ipv4_public = secrets.net.ipv4;
      ppoe = {
        user = secrets.net.ppoe_username;
        password = secrets.net.ppoe_password;
      };

      common-vlan = {
        id = 10;
        name = "vlan10";
        ipv4 = {
          subnet =  "192.168.10.0";
          gateway = "192.168.10.1";
          mask = "24";
          dhcp_pool = "192.168.10.150 - 192.168.10.250";
        };
        ipv6 = {
          subnet  = "${secrets.net.ipv6}10::";
          gateway = "${secrets.net.ipv6}10::1";
          mask = "64";
        };
        members = {
          tvbox      = { mac = "b6:82:72:10:17:78"; ip = "192.168.10.160"; hostname = "tv-box"; };
          boarder    = { mac = "d4:f3:2d:81:20:d6"; ip = "192.168.10.164"; hostname = "boarder"; };
          t14g6_wifi = { mac = "10:f6:0a:db:d6:fc"; ip = "192.168.10.188"; hostname = "t14g6_wifi"; };
          t14g6      = { mac = "e8:80:88:d3:7e:0d"; ip = "192.168.10.186"; hostname = "t14g6"; };
          pergola_polk = { mac = "94:4f:4c:03:5d:2c"; ip = "192.168.10.152"; hostname = "pergola_polk"; };
          dnevna_polk  = { mac = "b0:1f:81:3e:62:b5"; ip = "192.168.10.154"; hostname = "dnevna_polk"; };
        };
      };
      guest-vlan = {
        id = 20;
        name = "vlan20";
        ipv4 = {
          subnet =  "192.168.20.0";
          gateway = "192.168.20.1";
          mask = "24";
          dhcp_pool = "192.168.20.150 - 192.168.20.250";
        };
        ipv6 = {
          subnet  = "${secrets.net.ipv6}20::";
          gateway = "${secrets.net.ipv6}20::1";
          mask = "64";
        };
      };
      iot-vlan = {
        id = 30;
        name = "vlan30";
        ipv4 = {
          subnet =  "192.168.30.0";
          gateway = "192.168.30.1";
          mask = "24";
          dhcp_pool = "192.168.30.200 - 192.168.30.254";
        };
        ipv6 = {
          subnet =  "${secrets.net.ipv6}30::";
          gateway = "${secrets.net.ipv6}30::1";
          mask = "64";
        };
        members = {
          orca =                  { mac = "00:0a:5c:c0:3f:d1"; ip = "192.168.30.160"; allow_out = false; hostname = "orca-tc"; };
          worx =                  { mac = "4c:75:25:45:52:bc"; ip = "192.168.30.127"; allow_out = true;  hostname = "worx"; };
          power_meter_leaf =      { mac = "fc:67:1f:7e:4e:61"; ip = "192.168.30.128"; allow_out = false; hostname = "tuya-power-meter-leaf"; };
          doorbell =              { mac = "ec:71:db:98:bf:d6"; ip = "192.168.30.158"; allow_out = true;  hostname = "reolink-doorbell"; };
          sesalec-nadstropje =    { mac = "24:18:c6:12:64:cf"; ip = "192.168.30.162"; allow_out = false; hostname = "sesalec-nadstropje"; };
          sesalec-klet =          { mac = "64:90:c1:0a:7f:2a"; ip = "192.168.30.163"; allow_out = false; hostname = "sesalec-klet"; };
          solaredge =             { mac = "84:d6:c5:57:51:dc"; ip = "192.168.30.164"; allow_out = true;  hostname = "solaredge"; };
          yeelink_pisarna =       { mac = "5c:e5:0c:36:6b:99"; ip = "192.168.30.165"; allow_out = false; hostname = "yeelink-light-mono4miio95"; };
          tesla =                 { mac = "4c:fc:aa:a8:46:aa"; ip = "192.168.30.166"; allow_out = true;  hostname = "tesla"; };
          sesalec-pritlicje =     { mac = "70:c9:32:53:3d:16"; ip = "192.168.30.167"; allow_out = false; hostname = "sesalec-pritlicje"; };
          pomivalc =              { mac = "68:a4:0e:0f:59:cd"; ip = "192.168.30.168"; allow_out = true;  hostname = "bosch-smv68tx06e-68a40e0f59cd"; };
          charger_leaf =          { mac = "bc:35:1e:da:2d:0f"; ip = "192.168.30.212"; allow_out = false; hostname = "tuya-leaf-charger"; };
          tv =                    { mac = "1c:30:08:ce:49:45"; ip = "192.168.30.211"; allow_out = false; hostname = "tv"; };
          os =                    { ip = "192.168.30.12"; hostname = "os"; allow_out = false; };
          printer =               { ip = "192.168.30.7"; hostname = "printer"; allow_out = false; };
          reo-terasa_1 =          { ip = "192.168.30.80"; hostname = "reo-terasa_1"; allow_out = false; };
          reo-terasa_2 =          { ip = "192.168.30.78"; hostname = "reo-terasa_2"; allow_out = false; };
          reo-dvorisce =          { ip = "192.168.30.85"; hostname = "reo-dvorisce"; allow_out = false; };
          reo-dnevna =            { ip = "192.168.30.56"; hostname = "reo-dnevna"; allow_out = false; };
          reo-jedilnica =         { ip = "192.168.30.57"; hostname = "reo-jedilnica"; allow_out = false; };
          reo-sredina =           { ip = "192.168.30.58"; hostname = "reo-sredina"; allow_out = false; };
          rgbw2-nad-tv                          = { ip = "192.168.30.11"; hostname = "rgbw2-nad-tv"; allow_out = false; }; # esphome
          namakanje-pulse-monitor               = { ip = "192.168.30.13"; hostname = "namakanje-pulse-monitor"; allow_out = false; }; # esphome
          Shelly-button                         = { ip = "192.168.30.14"; hostname = "Shelly-button"; allow_out = false; }; # Shelly-button
          cc1101-fan                            = { ip = "192.168.30.15"; hostname = "cc1101-fan"; allow_out = false; }; # esphome
          sf15-postelja-tom                     = { ip = "192.168.30.18"; hostname = "sf15-postelja-tom"; allow_out = false; }; # esphome
          Wled-evelin                           = { ip = "192.168.30.19"; hostname = "Wled-evelin"; allow_out = false; }; # wled
          wled-spalnica                         = { ip = "192.168.30.20"; hostname = "wled-spalnica"; allow_out = false; }; # wled
          rgbw2-led-nadstresek                  = { ip = "192.168.30.21"; hostname = "rgbw2-led-nadstresek"; allow_out = false; }; # esphome
          rgbw2-stopnice-spodaj                 = { ip = "192.168.30.22"; hostname = "rgbw2-stopnice-spodaj"; allow_out = false; }; # esphome
          rgbw2-kuhinja-otok                    = { ip = "192.168.30.23"; hostname = "rgbw2-kuhinja-otok"; allow_out = false; }; # esphome
          sh1pm-rele-garazna-vrata              = { ip = "192.168.30.24"; hostname = "sh1pm-rele-garazna-vrata"; allow_out = false; }; # esphome
          rgbw2-led-pergola                     = { ip = "192.168.30.25"; hostname = "rgbw2-led-pergola"; allow_out = false; }; # esphome
          sh1pm-tom-nocna-21-4                  = { ip = "192.168.30.26"; hostname = "sh1pm-tom-nocna-21-4"; allow_out = false; }; # esphome
          sh1pm-zg-hodnik-18-2                  = { ip = "192.168.30.27"; hostname = "sh1pm-zg-hodnik-18-2"; allow_out = false; }; # esphome
          sh1pm-sp-kop-ogl-22-3                 = { ip = "192.168.30.29"; hostname = "sh1pm-sp-kop-ogl-22-3"; allow_out = false; }; # esphome
          sh25-klet-fasada-nerabljen-14-1       = { ip = "192.168.30.31"; hostname = "sh25-klet-fasada-nerabljen-14-1"; allow_out = false; }; # esphome
          sh1pm-pisarna-12-2                    = { ip = "192.168.30.32"; hostname = "sh1pm-pisarna-12-2"; allow_out = false; }; # esphome
          rgbw2-stopnice-zgoraj                 = { ip = "192.168.30.34"; hostname = "rgbw2-stopnice-zgoraj"; allow_out = false; }; # esphome
          sh1pm-evan-strop-19-1                 = { ip = "192.168.30.35"; hostname = "sh1pm-evan-strop-19-1"; allow_out = false; }; # esphome
          sh1pm-zg-kop-led-trak-23-4            = { ip = "192.168.30.36"; hostname = "sh1pm-zg-kop-led-trak-23-4"; allow_out = false; }; # esphome
          sh1pm-evelin-strop-20-1               = { ip = "192.168.30.39"; hostname = "sh1pm-evelin-strop-20-1"; allow_out = false; }; # esphome
          sh1pm-kurilnica-strop-12-5            = { ip = "192.168.30.40"; hostname = "sh1pm-kurilnica-strop-12-5"; allow_out = false; }; # esphome
          sh25-zg-kop-strop-23-1-rad-23-2       = { ip = "192.168.30.41"; hostname = "sh25-zg-kop-strop-23-1-rad-23-2"; allow_out = false; }; # esphome
          sh1pm-predprostor-strop-11-1          = { ip = "192.168.30.42"; hostname = "sh1pm-predprostor-strop-11-1"; allow_out = false; }; # esphome
          sh1pm-ponk-luc-12-4                   = { ip = "192.168.30.44"; hostname = "sh1pm-ponk-luc-12-4"; allow_out = false; }; # esphome
          sh1pm-zunanje-stopnice-11-3           = { ip = "192.168.30.45"; hostname = "sh1pm-zunanje-stopnice-11-3"; allow_out = false; }; # esphome
          sh1pm-terasa-fasada-vzhod-13-2        = { ip = "192.168.30.46"; hostname = "sh1pm-terasa-fasada-vzhod-13-2"; allow_out = false; }; # esphome
          sh1pm-pod-stopnicami-11-5             = { ip = "192.168.30.47"; hostname = "sh1pm-pod-stopnicami-11-5"; allow_out = false; }; # esphome
          sh1pm-fasada-nad-vhodom-11-7          = { ip = "192.168.30.48"; hostname = "sh1pm-fasada-nad-vhodom-11-7"; allow_out = false; }; # esphome
          sh1pm-sp-kop-led-trak-22-4            = { ip = "192.168.30.49"; hostname = "sh1pm-sp-kop-led-trak-22-4"; allow_out = false; }; # esphome
          sh1pm-zg-kop-ogl-23-3                 = { ip = "192.168.30.50"; hostname = "sh1pm-zg-kop-ogl-23-3"; allow_out = false; }; # esphome
          sh25-sp-kop-strop-22-1-rad-22-2       = { ip = "192.168.30.51"; hostname = "sh25-sp-kop-strop-22-1-rad-22-2"; allow_out = false; }; # esphome
          sh1pm-anja-nocna-21-3                 = { ip = "192.168.30.53"; hostname = "sh1pm-anja-nocna-21-3"; allow_out = false; }; # esphome
          hp-pulse-monitor                      = { ip = "192.168.30.55"; hostname = "hp-pulse-monitor"; allow_out = false; }; # esphome
          ir-hob2hood                           = { ip = "192.168.30.66"; hostname = "ir-hob2hood"; allow_out = false; }; # esphome
          esp01s-vhodna-omara                   = { ip = "192.168.30.67"; hostname = "esp01s-vhodna-omara"; allow_out = false; }; # esphome
          sh25-jedil-14-1-terasa-14-2           = { ip = "192.168.30.72"; hostname = "sh25-jedil-14-1-terasa-14-2"; allow_out = false; }; # esphome
          l2420-ponk                            = { ip = "192.168.30.73"; hostname = "l2420-ponk"; allow_out = false; }; # esphome
          ld2410-pisarna                        = { ip = "192.168.30.74"; hostname = "ld2410-pisarna"; allow_out = false; }; # esphome
          ld2420-predsoba                       = { ip = "192.168.30.75"; hostname = "ld2420-predsoba"; allow_out = false; }; # esphome
          shelly_3EM                            = { ip = "192.168.30.77"; hostname = "shelly 3EM"; allow_out = false; }; # shelly 3EM
          ld2420-garaza                         = { ip = "192.168.30.79"; hostname = "ld2420-garaza"; allow_out = false; }; # esphome
          ld2410-hodnik-zgoraj                  = { ip = "192.168.30.81"; hostname = "ld2410-hodnik-zgoraj"; allow_out = false; }; # esphome
          ld2410-kurilnica                      = { ip = "192.168.30.82"; hostname = "ld2410-kurilnica"; allow_out = false; }; # esphome
          esp01s-sp-kop-glade                   = { ip = "192.168.30.83"; hostname = "esp01s-sp-kop-glade"; allow_out = false; }; # esphome
          esp01s-vhodna-vrata-domofon           = { ip = "192.168.30.84"; hostname = "esp01s-vhodna-vrata-domofon"; allow_out = false; }; # esphome
          sh25pm-srednje-12-1-fan-12-3          = { ip = "192.168.30.86"; hostname = "sh25pm-srednje-12-1-fan-12-3"; allow_out = false; }; # esphome
          sh25pm-grz-strp-sp-12-1-zd-12-2       = { ip = "192.168.30.87"; hostname = "sh25pm-grz-strp-sp-12-1-zd-12-2"; allow_out = false; }; # esphome
          sh25pm-dnevna-stenske-12-5-12-6       = { ip = "192.168.30.88"; hostname = "sh25pm-dnevna-stenske-12-5-12-6"; allow_out = false; }; # esphome
          sh25pm-spal-trac-21-1-strp-21-2       = { ip = "192.168.30.89"; hostname = "sh25pm-spal-trac-21-1-strp-21-2"; allow_out = false; }; # esphome
          sh1pm-kuhinja-strop-13-1              = { ip = "192.168.30.91"; hostname = "sh1pm-kuhinja-strop-13-1"; allow_out = false; }; # esphome
          Pzem-it-gear                          = { ip = "192.168.30.92"; hostname = "Pzem-it-gear"; allow_out = false; }; # power
          duo-tracna-2                          = { ip = "192.168.30.95"; hostname = "duo-tracna-2"; allow_out = false; }; # esphome
          duo-tracna-1                          = { ip = "192.168.30.96"; hostname = "duo-tracna-1"; allow_out = false; }; # esphome
          duo-tracna-4                          = { ip = "192.168.30.97"; hostname = "duo-tracna-4"; allow_out = false; }; # esphome
          duo-tracna-3                          = { ip = "192.168.30.98"; hostname = "duo-tracna-3"; allow_out = false; }; # esphome
          pzem-test                             = { ip = "192.168.30.99"; hostname = "pzem-test"; allow_out = false; }; # power
          ld2410_dnevna_kavc                    = { ip = "192.168.30.120"; hostname = "ld2410_dnevna_kavc"; allow_out = false; }; # esphome
          lux_meter_pergola                     = { ip = "192.168.30.121"; hostname = "lux_meter_pergola"; allow_out = false; }; # esphome
          ld2420-jedilnica-kuhinja              = { ip = "192.168.30.122"; hostname = "ld2420-jedilnica-kuhinja"; allow_out = false; }; # esphome
          env-spalnica                          = { ip = "192.168.30.146"; hostname = "env-spalnica"; allow_out = false; }; # esphome
          env-evelin                            = { ip = "192.168.30.147"; hostname = "env-evelin"; allow_out = false; }; # esphome
          env-evan                              = { ip = "192.168.30.148"; hostname = "env-evan"; allow_out = false; }; # esphome
          env-dnevna                            = { ip = "192.168.30.149"; hostname = "env-dnevna"; allow_out = false; }; # esphome
          pralni-stroj                          = { mac = "c4:4f:33:d7:4a:e2"; ip = "192.168.30.201"; allow_out = false; hostname = "pralni-stroj"; }; # tasmota, dhcp
          pog_za_kavcom_14-5                    = { mac = "e0:98:06:8d:1a:10"; ip = "192.168.30.202"; allow_out = false; hostname = "pog_za_kavcom_14-5"; }; # tasmota, dhcp
          delock_susilni_stroj                  = { mac = "d8:f1:5b:d8:43:8b"; ip = "192.168.30.203"; allow_out = false; hostname = "delock_susilni_stroj"; }; # tasmota, dhcp
          terasa_pog_14-4                       = { mac = "98:f4:ab:f3:64:51"; ip = "192.168.30.205"; allow_out = false; hostname = "terasa_pog_14-4"; }; # tasmota, dhcp
          dnevna_pog_14-6                       = { mac = "bc:dd:c2:77:a3:c4"; ip = "192.168.30.222"; allow_out = false; hostname = "dnevna_pog_14-6"; }; # tasmota, dhcp
          cms-vlaga-zemlje-trava                = { ip = "192.168.30.225"; hostname = "cms-vlaga-zemlje-trava"; allow_out = false; }; # esphome
          terasa_pergola_pog_14-3               = { mac = "4c:75:25:34:8c:dd"; ip = "192.168.30.227"; allow_out = false; hostname = "terasa_pergola_pog_14-3"; }; # tasmota, dhcp
          tesla_charger                         = { mac = "80:64:7c:33:57:a2"; ip = "192.168.30.228"; allow_out = false; hostname = "tesla_charger"; }; # tasmota, dhcp
          pogon-2832                            = { mac = "b8:d6:1a:8a:eb:10"; ip = "192.168.30.246"; allow_out = false; hostname = "pogon-2832"; }; # tasmota, dhcp
          pogon-vzhod-13-3-5680                 = { mac = "40:22:d8:d9:76:30"; ip = "192.168.30.247"; allow_out = false; hostname = "pogon-vzhod-13-3-5680"; }; # tasmota, dhcp
          kuhinja_pog_13-4                      = { mac = "98:f4:ab:f3:57:ab"; ip = "192.168.30.248"; allow_out = false; hostname = "kuhinja_pog_13-4"; }; # tasmota, dhcp
        };
      };
      server-vlan = {
        id = 40;
        name = "vlan40";
        ipv4 = {
          subnet =  "192.168.40.0";
          gateway = "192.168.40.1";
          mask = "24";
        };
        ipv6 = {
          subnet =  "${secrets.net.ipv6}40::";
          gateway = "${secrets.net.ipv6}40::1";
          mask = "64";
        };
        members = {
          zenki = { ip = "192.168.40.15"; hostname = "zenki"; };
        };
      };
      mgmt-vlan = {
        id = 99;
        name = "vlan99";
        ipv4 = {
          subnet =  "192.168.99.0";
          gateway = "192.168.99.1";
          mask = "24";
        };
        ipv6 = {
          subnet =  "${secrets.net.ipv6}99::";
          gateway = "${secrets.net.ipv6}99::1";
          mask = "64";
        };
        members = {
          sensei =    { ip = "192.168.99.1"; ipv6 = "${secrets.net.ipv6}99::1"; hostname = "sensei"; };
          pretikalo = { ip = "192.168.99.2"; hostname = "pretikalo"; };
          ap =        { ip = "192.168.99.101"; hostname = "ap"; };
          ap2 =       { ip = "192.168.99.102"; hostname = "ap2"; };
        };
      };
      lab-vlan = {
        id = 69;
        name = "vlan69";
        ipv4 = {
          subnet = "192.168.69.0";
          gateway = "192.168.69.1";
          mask = "24";
          dhcp_pool = "192.168.69.100 - 192.168.69.200";
        };
        ipv6 = {
          subnet = "${secrets.net.ipv6}69::";
          gateway = "${secrets.net.ipv6}69::1";
          mask = "64";
        };
      };

      wireguard = {
        ipv4 = {
	        gateway = "192.168.19.1";
	        subnet = "192.168.19.0";
	        mask = "24";
	      };
        ipv6 = {
	        gateway = "${secrets.net.ipv6}19::1";
	        public_if = "${secrets.net.ipv6}77::1";
	      };
        clients = {
          tom = {
            ipv4 = "192.168.19.2";
            ipv6 = "${secrets.net.ipv6}19::2";
            pub_key = "OZJgG/APSP6mwy68A13+JHgNN53j5Huj1+jn+oQmPxk=";
          };
        };
      };
    };


    zenki = {
      hostname = "zenki";
      fqdn = "zenki.${secrets.net.domain}";
      interface_mac = "f4:52:14:87:bd:20";
      interface_name = "eth10g";
      server-vlan = {
        interface_name = "eth10g.40";
  	    ipv4Address = "192.168.40.15";
        ipv6Address = "${secrets.net.ipv6}40::15";
      };
      lab-vlan = {
        interface_name = "eth10g.69";
        ipv4Address = "192.168.69.15";
        ipv6Address = "${secrets.net.ipv6}69::15";
      };
      containers = {
        prefix = "10.0";
        subnet = "10.0.0.0/16";
        prefix6 = "${secrets.net.ipv6}00";
        subnet6 = "${secrets.net.ipv6}00::/64"; # ff00
        dnsDomain = "zenki.internal";
      };
    };

    lenko = {
      hostname = "lenko";
    };

    boarder = {
      hostname = "boarder";
    };
    
    horse = {
      hostname = "horse";
    };

    vps = {
      ipv4Address = secrets.net.vps_ip;
    };
  };
}
