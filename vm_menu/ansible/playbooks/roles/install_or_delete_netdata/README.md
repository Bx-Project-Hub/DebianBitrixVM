# Manage Netdata

Entry point: `install_or_delete_netdata.yaml`. The add-ons menu selects `netdata_action=INSTALL` or `DELETE`.

Installation uses the bundled kickstart script when available and can fall back to a remote download. The role integrates Netdata with Nginx, configures HTTP authentication and provides monitoring through HTTPS `/netdata/`. Direct `19999/tcp` access is optional and is managed through Server → F. Installing and removing the add-on preserves administrator-selected firewall rules.

Check `netdata.service` and confirm that the dashboard requires authentication. Store generated access credentials outside project documentation.
