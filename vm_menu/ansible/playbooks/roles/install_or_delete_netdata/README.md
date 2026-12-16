# Manage Netdata

Entry point: `install_or_delete_netdata.yaml`. The add-ons menu selects `netdata_action=INSTALL` or `DELETE`.

Installation uses the bundled kickstart script when available and can fall back to a remote download. The role integrates Netdata with Nginx, configures HTTP authentication and adds an nftables rule when the firewall configuration is present. Removal clears the role's monitoring configuration and firewall rule.

Check `netdata.service` and confirm that the dashboard requires authentication. Store generated access credentials outside project documentation.
