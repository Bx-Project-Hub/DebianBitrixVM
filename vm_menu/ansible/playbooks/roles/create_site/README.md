# Create a Bitrix site

Entry point: `create_site.yaml` or menu item `2`. The playbook expects an installed BitrixVM environment and a domain with an unused site directory.

- `mode=full` prepares a site directory, database, database user and Bitrix configuration. It uses bundled installation files when available.
- `mode=link` creates links to the selected source site's shared resources. The source must have a Bitrix core.
- Both modes install Nginx and Apache virtual hosts. Site Nginx templates listen on IPv4 and IPv6, reserve `/.well-known/acme-challenge/` for HTTP-01 and exclude it from the HTTP-to-HTTPS redirect. HTTPS setup and agent scheduling depend on the playbook inputs.

After the run, check both web-server configurations and open the intended host. For `link` sites, also verify that the shared resources resolve to the intended source.

Menu item `2` shows compact Ansible progress and the final recap. The complete run is recorded under `/root/bitrixvm-menu.XXXXXX` (`full.log`, `success.log`, `attention.log`), including skipped conditional tasks. The menu reports the playbook exit code on failure.
