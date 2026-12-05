{{flutter_js}}
{{flutter_build_config}}

// Load the rendering engine (CanvasKit) from this site instead of Google's
// CDN (www.gstatic.com), so the app still starts when that CDN is slow or
// blocked by a firewall, ad blocker or school network.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
