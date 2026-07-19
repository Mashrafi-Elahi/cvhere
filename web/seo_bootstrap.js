(function () {
  'use strict';

  var productionOrigin = 'https://cvhere.me';
  var path = window.location.pathname || '/';
  var normalizedPath =
      path.length > 1 ? path.replace(/\/+$/, '') : '/';
  var indexable = normalizedPath === '/' || normalizedPath === '/u/demo';
  var canonical = document.createElement('link');
  var robots = document.querySelector('meta[name="robots"]');
  var openGraphUrl = document.querySelector('meta[property="og:url"]');
  var canonicalUrl = productionOrigin + normalizedPath;

  canonical.rel = 'canonical';
  canonical.href = canonicalUrl;
  document.head.appendChild(canonical);

  if (robots && !indexable) {
    robots.content = 'noindex, nofollow, noarchive';
  }
  if (openGraphUrl) {
    openGraphUrl.content = canonicalUrl;
  }
})();
