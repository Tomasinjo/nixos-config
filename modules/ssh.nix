{ config, lib, pkgs, ... }:


# generated with on lenko as tom: ssh-keygen -t mldsa44-ed25519 -C "tom@lenko" -f /home/tom/.ssh/deploy_rs
# private key saved to bitwarden
let
  deployKeys = [
    "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAZ9YFLTYCcqTQC6ziXiOiXulxk6pYixWhKLChb521XNYpLTt0DmbOEqHadU13i2eCglwlon2ZxmVXKCA+PWGdGg5HcrfSGCdQKfvbq1zg5JEsukZGxKSBq2f3s53pDzTqfP2jD2Aly+Gx82ZFqFVcoi31dbcfjRwQ0jMnSyECvlgj/XRU4Ajiy5HdRdeG0dMTD+DkhGXCvw7WcEsogzbDnoch1utcPq2YrvUi2hcwGS+l1beqV9R98VzfbWfMy3fVKn/w8N06smBsalzmzzQzPim7xvn9VrLkq/6Pa42o80qS8/6WwDWG3wsQUa3brssNLwpa7kBdYE6Y9LlfNlYAEqYHnI4XoAnssPwasfU6gVipDWKf7MfaLKpzNoiSnYwULyveQ8glKrkH4bdkfIRfkWU+tUYELdm4xK6NF7lIoPIbJHbBFUcqmqvep4HgYltskvqq4NzXSTE9FSfr2iTfW/Tl/SGBhd/tBJOgBTnsMby867drXe6YJadxvDe09CICU8n9DWfRLd6OxTHalbSa6Bw2QEIhHgB7F5f8pWRHknYu2AtQfpZf+ktwsNkpEL37OhPhDsukNcAMg1QAt1XH8nEg114rm+7J1sCs95E8qy47W1GINvRY442UXWwSDiueebpO2Y2dWlaRfSvLA5WVsxDbT7NQMWgdgul7D0HhjyUudbLMS0amholoGJxnlktlzHRRo9zEi6aLv65CWub2B0r79p2DkMa3f+E83HgfMLnjIJmL7KdQQ+I5Qyz0pS4FJBT4fEgH1L4T4g7NUIAppeZxZrP32VRFbmzcBppNcSLtiJHKP8K35j1DtM2HKHXH3TYEwuEvZOpGp8CTRXGfDzUyXLy/uM1F+mBMSFpwp06OLi+euXyk8sNuhXpmhWvlxNRj4VXdue1/zF9WfHw+S+8iNDfywFDkUQ0qMX4uuL/aTmO3/BKo+hZyaUaI/SUxYIhOlx6R5EHEUiPqYAzUqrkb0p6pv5626TRbC/Fd8Kyxv5hp8tynp49RXOlXe/wC/nl0+9EtB3N4I9H6JFt8K353iK/tXbIabxwhIjkLVCKv/fhhBBaJXGzcwSBwVFdKe2Dz8nQl1DSjfIKEAItz4psDRqCnPnWqdKCBWQxImdQhXg3DbdtrYgKYFWqHxU9SP93wmWW7CGShzYfTRsVLhs4P83DD7KenNjfhN6ViTIxoLdzSiLhVYxQpV3F7urcKpqwjGku+cGqXBhe8UGrqremKdHZLCTHqKhEZo/8kTSmiv7FxB9AllEMyBQqwUqDC6nBKyfQh3yqxbTdgv8zAW33PoAYJbC8QqWt8mWmKVvDPF34aSjeTIVQxEmW+fBoQQoAuB09CJu6sbBV0LnsAZAVtJcDWGXSDP6TblL9Kft32ru/HcZliJHvQzrHA6t9kj471usYGFnm6/BU+ITKyaYRX8twJNr8zdCdRVkMHPCzFHXUgRx/1esQOlKJ995mauzUVj/rTdrMQDF5FeapSELC5GylVwoD7zAnrb3v7/c7G1wQU41Dnb3LCiE3bWm1MJ5DwPDF18NAXX3y3iTBGLBwOCRKqcIXo7Nbx9aQNiua+bBPHsGgG0eEQB9w1c2Hj8bZtjqTMxRUReqoR6NwIxaZ3aCy54Nrg3vxZeA9TtXLNkxZuwL1abcTnn/+pg2a89u94NtkOr1l9LZl8AMb4cuzrbEW+HFPaq7NGAyBbYuKOkt5+nvNsnOd4jsesn2CGGLXBW7eo7BYaYgtq7291Qaq1Yh3MN6Bd2DailEUX4LdwvKjvou35u7AgigrMj0Xb tom@lenko"
  ];
in
{
  options.modules.ssh = {
    sshLocalhostOnly = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Bind sshd to loopback only, so the host can be self-deployed
        (deploy-rs connects to 127.0.0.1) without exposing SSH to the network.
      '';
    };
  };

  config = {
    services.openssh = {
      enable = true;
      settings = {
        PermitRootLogin = "prohibit-password";
        PasswordAuthentication = true;
      };
    } // lib.optionalAttrs config.modules.ssh.sshLocalhostOnly {
      listenAddresses = [ { addr = "127.0.0.1"; port = 22; } ];
    };

    users.users.root.openssh.authorizedKeys.keys = deployKeys;

    environment.systemPackages = [ pkgs.kitty.terminfo ];  # for hosts without kitty, but with ssh: this fixes weird char echoing
  };
}
