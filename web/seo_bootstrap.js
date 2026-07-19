(function () {
  'use strict';

  var productionOrigin = 'https://cvhere.me';
  var path = window.location.pathname || '/';
  var normalizedPath =
      path.length > 1 ? path.replace(/\/+$/, '') : '/';
  var indexable =
      normalizedPath === '/' ||
      normalizedPath === '/blog' ||
      normalizedPath === '/u/demo' ||
      normalizedPath === '/demo/insights';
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
    document.title = 'Did they open my CV? | CVHere Blog';
    if (description) {
      description.content =
          'Why CVHere turns application silence into honest, anonymous CV view insights without pretending to identify visitors.';
    }
    if (openGraphTitle) {
      openGraphTitle.content = 'Did they even open my CV?';
    }
    if (openGraphDescription) {
      openGraphDescription.content =
          'A CSE student and developer explains why CVHere gives job seekers one honest signal after they share a résumé.';
    }
  } else if (normalizedPath === '/demo/insights') {
    document.title = 'CV View Insights Demo | CVHere';
    if (description) {
      description.content =
          'Preview the fictional owner-only CV analytics dashboard without creating an account.';
    }
    if (openGraphTitle) {
      openGraphTitle.content = 'CV View Insights Demo';
    }
    if (openGraphDescription) {
      openGraphDescription.content =
          'See the privacy-aware activity, sources and tracked-link performance a CVHere owner sees after sign-in.';
    }
  }
})();
