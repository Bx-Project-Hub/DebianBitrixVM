# Manage the file conversion server

Entry point: `install_or_delete_file_conversion_server.yaml`, called from the add-ons menu. Set `file_conversion_server_action` to `INSTALL` or `DELETE`.

The installation configures Erlang and RabbitMQ, LibreOffice, FFmpeg and the Transformer worker. It configures the portal with its public URL when the default site has a bound domain, and uses the local RabbitMQ broker. The role reuses the portal’s existing broker credentials and runs temporary PHP scripts outside the site document root. Removal stops and removes the worker and RabbitMQ and cleans up the associated portal configuration.

Check the add-on status in menu `8`, then submit a small conversion from the portal to confirm the full path works. A portal without the Bitrix module leaves the worker stopped until the module becomes available.
