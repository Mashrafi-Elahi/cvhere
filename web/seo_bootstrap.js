(function () {
  'use strict';

  var productionOrigin = 'https://cvhere.me';
  var path = window.location.pathname || '/';
  var normalizedPath =
      path.length > 1 ? path.replace(/\/+$/, '') : '/';
  var indexable =
      normalizedPath === '/' ||
      normalizedPath === '/blog' ||
      normalizedPath === '/u/demo';
  var canonical = document.createElement('link');
  var robots = document.querySelector('meta[name="robots"]');
  var openGraphUrl = document.querySelector('meta[property="og:url"]');
  var description = document.querySelector('meta[name="description"]');
  var openGraphTitle = document.querySelector('meta[property="og:title"]');
  var openGraphDescription =
      document.querySelector('meta[property="og:description"]');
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
  if (normalizedPath === '/blog') {
    document.title = 'Did they open my CV? | CVHere Founder Blog';
    if (description) {
      description.content =
          'Why CVHere turns application silence into honest, anonymous CV view insights without pretending to identify visitors.';
    }
    if (openGraphTitle) {
      openGraphTitle.content = 'Did they even open my CV?';
    }
    if (openGraphDescription) {
      openGraphDescription.content =
          'Why Mashrafi Elahi built CVHere to give job seekers one honest signal after they share a résumé.';
    }
  }
})();
