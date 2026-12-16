# Manage the Bitrix restore script

Entry point: `manage_restore_script.yaml`, called from the add-ons menu. The role accepts `restore_script_action=PLACE` or `REMOVE`.

1. Select the destination site. `PLACE` downloads `restore.php` from the official Bitrix source if the file is absent and reports its SHA-256 checksum.
2. Restrict access to the restore page while using it. Complete the recovery and validate the portal.
3. Run `REMOVE` for the same site and verify that the restore page is no longer served.

Site creation leaves this file absent. The role writes action messages in Russian or English according to `menu_lang`.
