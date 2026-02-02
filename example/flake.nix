{
  inputs = {
    xnode-manager.url = "github:Openmesh-Network/xnode-manager";
    xnode-monetization.url = "github:Openmesh-Network/xnode-monetization";
    xnode-monetization-demo.url = "github:Openmesh-Network/xnode-monetization-demo";
    nixpkgs.follows = "xnode-monetization-demo/nixpkgs";
  };

  nixConfig = {
    extra-substituters = [
      "https://openmesh.cachix.org"
    ];
    extra-trusted-public-keys = [
      "openmesh.cachix.org-1:du4NDeMWxcX8T5GddfuD0s/Tosl3+6b+T2+CLKHgXvQ="
    ];
  };

  outputs = inputs: {
    nixosConfigurations.container = inputs.nixpkgs.lib.nixosSystem {
      specialArgs = {
        inherit inputs;
      };
      modules = [
        inputs.xnode-manager.nixosModules.container
        {
          services.xnode-container.xnode-config = {
            host-platform = ./xnode-config/host-platform;
            state-version = ./xnode-config/state-version;
            hostname = ./xnode-config/hostname;
          };
        }
        inputs.xnode-monetization.nixosModules.default
        inputs.xnode-monetization-demo.nixosModules.default
        (
          { lib, ... }:
          {
            # START USER CONFIG
            services.xnode-monetization.domains."xnode-monetization-demo" = {
              paths = [
                "/private"
                "/admin"
              ];
              accessList = {
                roles = {
                  "user".paths = "^\/private(?:\\?.*)?$";
                  "admin" = { };
                };
                users = {
                  "regex:^eth:.*$".role = "user";
                  "eth:519ce4c129a981b2cbb4c3990b1391da24e8ebf3".role = "admin";
                };
              };
            };
            services.xnode-monetization.externalSources = [
              {
                # echo -n '{ }' | sudo tee /xnode-monetization.json && chown xnode-monetization /xnode-monetization.json
                # echo -n '{ "xnode-monetization.container": { "eth:c9d5278cbb7bcf938f4a9098f4a7abc5da933ba1": {} } }' | sudo tee /xnode-monetization.json && chown xnode-monetization /xnode-monetization.json
                # systemctl restart xnode-monetization-source-update-path:-xnode\x2dauth.json
                source = "path:/xnode-monetization.json";

                restrictions.domains = "^xnode-monetization.container$";

                # Prevent access of eth:c9d5278cbb7bcf938f4a9098f4a7abc5da933ba1 even if allowed by /xnode-monetization.json
                # restrictions.domainSpecific = [
                #   {
                #     users = "^eth:519ce4c129a981b2cbb4c3990b1391da24e8ebf3$";
                #   }
                # ];

                # Prevent access to /admin even if allowed by /xnode-monetization.json
                # restrictions.domainSpecific = [
                #   {
                #     paths = "^\/private(?:\\?.*)?$";
                #   }
                # ];
              }
            ];
            # END USER CONFIG

            services.nginx = {
              enable = true;
              virtualHosts."xnode-monetization-demo" = {
                serverName = "xnode-monetization.container";
                enableACME = true;
                forceSSL = true;
                locations."/" = {
                  proxyPass = "http://127.0.0.1:3000"; # xnode-monetization-demo
                };
                # Separate location entries are requires if the root is not protected
                locations."/private" = {
                  proxyPass = "http://127.0.0.1:3000";
                };
                locations."/admin" = {
                  proxyPass = "http://127.0.0.1:3000";
                };
              };
            };

            # self-signed https certificate
            security.acme = {
              acceptTerms = true;
              defaults.email = "info@xnode-monetization.container";
            };
            systemd.services."acme-xnode-monetization.container".script =
              lib.mkForce ''echo "selfsigned only"'';

            services.xnode-monetization.enable = true;
            services.xnode-monetization-demo.enable = true; # Example application to protect

            networking.hostName = "xnode-monetization";
            networking.firewall.allowedTCPPorts = [
              80
              443
            ];
          }
        )
      ];
    };
  };
}
