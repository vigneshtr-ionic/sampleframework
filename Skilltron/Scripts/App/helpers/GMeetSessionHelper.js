Utils.namespace("Skilltron.app");

Skilltron.app.GMeetSessionHelper =  (function (){
  var accessToken = null;
  var expiry = null;

  var _setToken = function(tokenResponse) {
    accessToken = tokenResponse?.access_token;
    expiry = Date.now() + (tokenResponse?.expires_in * 1000);
  };

  var _getAccessToken = function () {
    return accessToken;
  }

  var _isSignedIn = function() {
    return accessToken && Date.now() < expiry;
  };
  
  return {
    setToken: _setToken,
    getAccessToken: _getAccessToken,
    isSignedIn: _isSignedIn
  }

})();

Heuristix.observable.mixin(Skilltron.app.GMeetSessionHelper);

module.exports = Skilltron.app.GMeetSessionHelper;

