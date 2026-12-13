// Old domains move to ergot.jaybulb.com for good; everything else is the static site in dist/.
const HOME = 'https://ergot.jaybulb.com';

export default {
  fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === 'noema.jaybulb.com') return Response.redirect(HOME + url.pathname + url.search, 301);
    if (url.hostname === 'evidna.jaybulb.com') {
      const path = url.pathname.startsWith('/biology') ? url.pathname : '/biology' + url.pathname;
      return Response.redirect(HOME + path + url.search, 301);
    }
    return env.ASSETS.fetch(request);
  },
};
