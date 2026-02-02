{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.services.xnode-monetization;
  xnode-monetization = pkgs.callPackage ./package.nix { };
in
{
  options = {
    services.xnode-monetization = {
      enable = lib.mkEnableOption "Enable Xnode Monetization";

      hostname = lib.mkOption {
        type = lib.types.str;
        default = "127.0.0.1";
        example = "0.0.0.0";
        description = ''
          The hostname under which the app should be accessible.
        '';
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 34402;
        example = 34402;
        description = ''
          The port under which the app should be accessible.
        '';
      };

      domains = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              bundles = lib.mkOption {
                type = lib.types.listOf (
                  lib.types.submodule {
                    options = {
                      resources = lib.mkOption {
                        type = lib.types.attrsOf lib.types.int;
                        default = { };
                        example = {
                          diamonds = 3;
                          emeralds = 1;
                        };
                        description = ''
                          Resources received after buying this bundle.
                        '';
                      };

                      paymentMethods = lib.mkOption {
                        type = lib.types.listOf (
                          lib.types.oneOf [
                            (lib.types.submodule {
                              options = {
                                type = lib.mkOption {
                                  type = lib.types.enum [ "eth:erc20" ];
                                  example = "eth:erc20";
                                  description = ''
                                    Payment method type.
                                  '';
                                };

                                chainId = lib.mkOption {
                                  type = lib.types.int;
                                  example = 1;
                                  description = ''
                                    EIP-155 chain id of the blockchain network. 
                                  '';
                                };

                                token = lib.mkOption {
                                  type = lib.types.str;
                                  example = "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2";
                                  description = ''
                                    Smart contract address of this asset.
                                  '';
                                };

                                amount = lib.mkOption {
                                  type = lib.types.int;
                                  example = 1500000;
                                  description = ''
                                    Amount of this asset to pay in 6 decimal (e.g. 1500000 represents 1.5).
                                  '';
                                };
                              };
                            })
                          ]
                        );
                        default = [ ];
                        example = [
                          {
                            type = "eth:erc20";
                            chainId = 1;
                            token = "0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2";
                            amount = 1500000;
                          }
                        ];
                        description = ''
                          Valid payment methods to acquire this bundle.
                        '';

                        expire = lib.mkOption {
                          type = lib.types.int;
                          example = 30 * 24 * 60 * 60;
                          description = ''
                            Expiration in seconds after purchase, 0 for never.
                          '';
                        };
                      };
                    };
                  }
                );
                default = [ ];
                example = [
                  {
                    resources = {
                      "diamonds" = 3;
                      "emeralds" = 1;
                    };
                    paymentMethods = [
                      # 5 USDT on Mainnet
                      {
                        type = "eth:erc20";
                        chainId = 1;
                        token = "0xdAC17F958D2ee523a2206206994597C13D831ec7";
                        amount = 5000000;
                      }
                    ];
                    # Unused resources will expire 30 days after purchase
                    expire = 30 * 24 * 60 * 60;
                  }
                  {
                    resources = {
                      "rubies" = 2;
                    };
                    paymentMethods = [
                      # 1.2 USDC on Mainnet
                      {
                        type = "eth:erc20";
                        chainId = 1;
                        token = "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48";
                        amount = 1200000;
                      }
                      # OR
                      # 0.9 USDC on Base
                      {
                        type = "eth:erc20";
                        chainId = 8453;
                        token = "0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913";
                        amount = 900000;
                      }
                    ];
                    # Resources will never expire
                    expire = 0;
                  }
                ];
                description = ''
                  Resource bundles available for purchase.
                '';
              };
            };
          }
        );
        default = { };
        example = {
          "example.com" = {
            bundles = [
              {
                resources = {
                  "diamonds" = 3;
                  "emeralds" = 1;
                };
                paymentMethods = [
                  {
                    type = "eth:erc20";
                    chainId = 1;
                    token = "0xdAC17F958D2ee523a2206206994597C13D831ec7";
                    amount = 5000000;
                  }
                ];
                expire = 30 * 24 * 60 * 60;
              }
            ];
          };
          "ruby.plopmenz.com" = {
            bundles = [
              {
                resources = {
                  "rubies" = 2;
                };
                paymentMethods = [
                  {
                    type = "eth:erc20";
                    chainId = 1;
                    token = "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48";
                    amount = 1200000;
                  }
                  {
                    type = "eth:erc20";
                    chainId = 8453;
                    token = "0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913";
                    amount = 900000;
                  }
                ];
                expire = 0;
              }
            ];
          };
        };
        description = ''
          Domain configuration of each domain that wants to use xnode-monetization. Should match desired nginx virtualHost name.
        '';
      };

      config = {
        eth = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                rpc = lib.mkOption {
                  type = lib.types.str;
                  example = "wss://chain.infura.io/ws/v3/api_key";
                  description = ''
                    RPC to interact with this blockchain. Should be a websocket for efficient smart contract event subscriptions.
                  '';
                };
              };
            }
          );
          default = { };
          example = {
            "1" = {
              rpc = "wss://mainnet.infura.io/ws/v3/api_key";
            };
          };
          description = ''
            Ethereum (compatible) chain settings.
          '';
        };

        reownProjectid = lib.mkOption {
          type = lib.types.str;
          default = "6afdeb3a0496b33061a69538819a9a7e";
          example = "6afdeb3a0496b33061a69538819a9a7e";
          description = ''
            Use a different reown project id.
          '';
        };
      };

      nginxConfig = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          example = false;
          description = ''
            Update the Nginx config to add auth to the configured domains and paths.
          '';
        };

        subpath = lib.mkOption {
          type = lib.types.str;
          default = "/xnode-monetization";
          example = "/auth";
          description = ''
            The subpath used for xnode-monetization endpoints.
          '';
        };

        loginPage = lib.mkOption {
          type = lib.types.str;
          default = "/xnode-monetization";
          example = "/xnode-monetization";
          description = ''
            The subpath to redirect unauthenticated users to.
          '';
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.xnode-monetization = { };
    users.users.xnode-monetization = {
      isSystemUser = true;
      group = "xnode-monetization";
    };

    systemd.services = lib.mkMerge (
      [
        {
          xnode-monetization = {
            wantedBy = [ "multi-user.target" ];
            description = "Web3 authenticator and login dashboard.";
            after = [ "network.target" ];
            environment = {
              HOST = cfg.hostname;
              PORT = builtins.toString cfg.port;
              XNODEAUTH_EXTERNALSOURCES = builtins.toJSON cfg.externalSources;
              XNODEAUTH_MEMORY = builtins.toJSON (
                builtins.listToAttrs (
                  lib.attrsets.foldlAttrs (
                    acc: domain: access:
                    acc
                    ++ [
                      (lib.attrsets.nameValuePair (
                        if (config.services.nginx.virtualHosts.${domain}.serverName == null) then
                          domain
                        else
                          config.services.nginx.virtualHosts.${domain}.serverName
                      ) access.accessList)
                    ]
                  ) [ ] cfg.domains
                )
              );
              XNODEAUTH_CONFIG = builtins.toJSON cfg.config;
            };
            serviceConfig = {
              ExecStart = "${lib.getExe xnode-monetization}";
              User = "xnode-monetization";
              Group = "xnode-monetization";
            };
          };
        }
      ]
      ++ (builtins.map (externalSource: {
        "xnode-monetization-source-update-${
          builtins.replaceStrings [ "/" "-" ] [ "-" "\x2d" ] externalSource.source
        }" =
          {
            description = "Update Xnode Auth external source ${externalSource.source}.";
            serviceConfig = {
              User = "xnode-monetization";
              Group = "xnode-monetization";
            };
            path = [ pkgs.curl ];
            script = ''
              curl http://${cfg.hostname}:${builtins.toString cfg.port}/xnode-monetization/api/internal/update_source --request POST --header "Content-Type: application/json" --data '{ "id": "${externalSource.source}" }'
            '';
          };
      }) cfg.externalSources)
    );

    services.nginx.virtualHosts = lib.mkIf cfg.nginxConfig.enable (
      lib.attrsets.mapAttrs (domain: access: {
        locations = lib.mkMerge [
          (builtins.listToAttrs (
            builtins.map (
              location:
              lib.attrsets.nameValuePair location {
                extraConfig = ''
                  auth_request /xnode-monetization/api/validate;
                  auth_request_set $auth_resp_xnode_auth_user $upstream_http_xnode_auth_user;
                  auth_request_set $auth_resp_xnode_auth_deny_reason $upstream_http_xnode_auth_deny_reason;
                  proxy_set_header Xnode-Auth-User $auth_resp_xnode_auth_user;
                  error_page 401 = @login;
                '';
              }
            ) access.paths
          ))
          {
            "${cfg.nginxConfig.subpath}" = {
              root = "${xnode-monetization}/share";
            };
            "${cfg.nginxConfig.subpath}/_astro" = {
              root = "${xnode-monetization}/share";
              extraConfig = ''
                add_header Cache-Control "public, max-age=31536000, immutable";
              '';
            };
            "${cfg.nginxConfig.subpath}/api" = {
              proxyPass = "http://127.0.0.1:${builtins.toString cfg.port}${cfg.nginxConfig.subpath}/api";
              extraConfig = ''
                proxy_set_header Host $server_name;
              '';
            };
            "${cfg.nginxConfig.subpath}/api/internal" = {
              extraConfig = ''
                return 403;
              '';
            };
            "${cfg.nginxConfig.subpath}/api/validate" = {
              proxyPass = "http://127.0.0.1:${builtins.toString cfg.port}${cfg.nginxConfig.subpath}/api/validate";
              extraConfig = ''
                proxy_set_header Host $server_name;
                proxy_set_header Path $request_uri;

                proxy_pass_request_body off;
                proxy_set_header Content-Length "";

                if ($request_method = OPTIONS ) {
                  return 200;
                }
              '';
            };
            "@login" = {
              return = "302 $scheme://$host${cfg.nginxConfig.loginPage}?redirect=$scheme://$host$request_uri&rejected=$auth_resp_xnode_auth_deny_reason";
            };
          }
        ];
      }) cfg.domains
    );
  };
}
