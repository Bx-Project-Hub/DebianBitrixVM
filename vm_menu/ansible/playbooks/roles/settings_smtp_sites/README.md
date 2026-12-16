# Configure SMTP for Bitrix sites

Entry point: `settings_smtp_sites.yaml` or menu item `7`. The role manages the msmtp wrapper and the account configuration. The menu supports a default account and per-site settings, including SMTP host, port, authentication and TLS.

Apply settings for the intended site or default account and send a test message from Bitrix. Consult the local mail log if delivery fails. Avoid putting SMTP credentials or copies of the live configuration into version control.
