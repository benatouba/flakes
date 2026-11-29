# Brave Sync (runtime enrollment)

The repo does not disable Sync; **creating/joining a chain must happen in Brave**,
not through a store-readable Nix option or an activation script. The existing
`.config/BraveSoftware` persistence retains this device's profile/enrollment.

1. In Brave open `brave://settings/braveSync` (or Settings → Sync) and choose
   **Start a new sync chain**, then the other device type.
2. On the other device open Brave's Sync settings and choose to scan/enter an
   existing chain code. Transfer the displayed QR/code **directly between your
   devices**; never paste it into chat, logs, screenshots, Git, Nix or shell
   commands. It grants access to the chain. Use the currently displayed code,
   not a stale saved code.
3. Review data categories on each device. Start with **bookmarks only**; enable
   history, open tabs or other categories only if you want those shared too.
   Keep passwords/autofill off unless separately wanted: Bitwarden already
   handles your passwords, and syncing extensions/settings may overlap HM.
4. Verify both devices appear and a synthetic test bookmark synchronizes.

Brave documents client-side encryption of Sync data. Encrypted selected data
is nevertheless transmitted to Brave's Sync service; service metadata such as
IP/timing can remain visible. This is distinct from local-only qutebrowser data.
Review Brave's privacy/Sync documentation for hosting, retention and transfers;
this repo does not choose a legal basis or a retention period. To stop syncing,
leave the chain in the UI. Deleting the Sync account affects **all** devices
and server-side data, so never do that as routine troubleshooting.

Sources: [setup](https://support.brave.com/hc/en-us/articles/360021218111),
[Sync design](https://support.brave.com/hc/en-us/articles/360059793111),
[privacy](https://brave.com/privacy/browser/).
