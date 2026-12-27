// EbonForge's own window, for computers without a browser that shows one without tabs. It's started with
// gjs -m window.js <address> <name of the app> <version of WebKit>
import Gio from 'gi://Gio';
import System from 'system';

const [address, id, version] = ARGV;
const modern = version === '6.0';
const Gtk = (await import(modern ? 'gi://Gtk?version=4.0' : 'gi://Gtk?version=3.0')).default;
const WebKit = (await import(modern ? 'gi://WebKit?version=6.0' : 'gi://WebKit2?version=4.1')).default;

const app = new Gtk.Application({ application_id: id, flags: Gio.ApplicationFlags.NON_UNIQUE });

app.connect('activate', () => {
  const window = new Gtk.ApplicationWindow({ application: app, title: 'EbonForge', default_width: 1240, default_height: 820, icon_name: id });
  const view = new WebKit.WebView({ hexpand: true, vexpand: true });

  view.get_settings().set_property('javascript-can-access-clipboard', true);
  view.connect('context-menu', () => true);
  view.connect('close', () => window.close());

  // it only ever shows EbonForge itself, everything else opens in the normal browser
  view.connect('decide-policy', (_, decision, kind) => {
    if (kind === WebKit.PolicyDecisionType.RESPONSE)
      return false;

    const to = decision.get_navigation_action().get_request().get_uri();

    if (to.startsWith(address.split('#')[0]) || to.startsWith('about:') || to.startsWith('blob:'))
      return false;

    decision.ignore();
    return true;
  });

  if (modern)
    window.set_child(view);
  else
    window.add(view);

  view.load_uri(address);

  if (modern)
    window.present();
  else
    window.show_all();
});

System.exit(await app.runAsync([]));
