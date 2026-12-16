# Manage PostgreSQL for Bitrix

Entry point: `install_or_delete_postgresql.yaml`. The add-ons menu passes `postgres_action=INSTALL` or `DELETE`.

Installation detects the PostgreSQL and active PHP versions, installs the PHP PostgreSQL modules, applies a memory preset, configures connection authentication and prepares the portal database and user. It enables `pgcrypto` and checks database connectivity. The memory preset is selected with `BS_POSTGRES_PRESET` in the menu configuration.

Use the database connection details reported by the installer. Keep credentials private. PostgreSQL can run alongside the original MySQL service.

**Removal deletes PostgreSQL data and configuration.** Back up every database you need to keep and verify how to restore it before using the removal action.
