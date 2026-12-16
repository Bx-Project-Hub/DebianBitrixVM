# Issue a site certificate

Entry point: `get_lets_encrypt_certificate.yaml`. The role calls Certbot using the site's webroot and configures the matching Nginx virtual host. The request can include the `www` name and enable the site's optional HTTP-to-HTTPS redirect.

Before requesting a certificate, configure DNS for each name and allow HTTP-01 traffic to reach port 80. After the run, check the certificate names, expiration and HTTPS response. The absence of a task failure alone is insufficient because the role allows some Certbot errors to pass.

For the existing primary portal, use menu item `B` and the separate `bind_primary_portal.yaml` playbook. It validates the origin and public endpoints and restores the previous configuration if validation fails.
