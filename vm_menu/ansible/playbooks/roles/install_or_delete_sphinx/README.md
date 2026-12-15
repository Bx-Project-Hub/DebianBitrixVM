# Manage Sphinx Search

Entry point: `install_or_delete_sphinx.yaml`. The add-ons menu selects `sphinx_action=INSTALL` or `DELETE`.

Installation deploys the Sphinx package, directories, project configuration and a systemd unit. It starts the service and checks that `searchd --status` responds before reporting success. The bundled configuration binds Sphinx to loopback. The updater replaces the previous bundled configuration by checksum and keeps locally edited configurations. Removal stops and disables the service, removes the unit and uninstalls the package.

Check `sphinxsearch.service` or the configured service name. Verify indexing and search from Bitrix once the portal's search settings are in place.
