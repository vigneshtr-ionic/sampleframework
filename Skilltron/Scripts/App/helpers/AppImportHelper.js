/**
 * App importer is a wrapper on top of
 * Systemjs which downloads js and css
 * files for a given App
 */

Utils.namespace("Skilltron.app");

var __applicationManifests = {};

var JS_EXTENSION = 'js';
var CSS_EXTENSION = 'css';

/**
 *
 * @param {function} fn
 * Curries the input function
 */
var curry = function(fn) {
    var args = Array.prototype.slice.call(arguments, 1).concat(fn.args || []);
    var len = fn.len || fn.length;
    var executable = fn.fn || fn;

    if (args.length < fn.length)
        return function () {
            return curry({
                args: args.concat( Array.prototype.slice.call(arguments) ),
                length: len,
                fn: executable
            });
        };
    return executable.apply(this, args);
}

/**
 *
 * @param {Array} funcs
 * composes the functions from right to left
 */
var compose = function(funcs){
    funcs = (funcs || []).reverse();
    return function() {
        return funcs.slice(1).reduce(function(res, fn) {
            return fn(res);
        }, funcs[0].apply(undefined, arguments));
    }
}

/**
 *
 * @param {string} str1
 * @param {string} str2
 * Checks for string equality between
 * two input strings
 */
var isStringMatch = curry(function(str1, str2) { return str1.toLowerCase() === str2.toLowerCase()});


/**
 *
 * @param {string} url
 * Gets the extension of given file url.
 * Returns undefined if no extension found.
 */
var getExtension = function(url) {return url.split('.').pop().split("?")[0]};

/**
 *
 * @param {string} ext
 * Checks whether supplied extension is
 * of type javascript
 */
var isJsExtension = isStringMatch(JS_EXTENSION);

/**
 *
 * @param {string} ext
 * Checks whether supplied extension is
 * of type css
 */
var isCssExtension = isStringMatch(CSS_EXTENSION);


/**
 *
 * @param {string} fileUrl
 * Given a file url this will return if
 * it is a JS file or not
 */
var isJsFile = compose([ isJsExtension, getExtension]);

/**
 *
 * @param {string} fileUrl
 * Given a file url this will return if
 * it is a JS file or not
 */
var isCssFile = compose([ isCssExtension, getExtension]);

/**
 *
 * @param {HtmlElement} parent
 * Gets all the link tags within given node
 */
var getAllLinks = function(parent) { return Array.prototype.slice.call(parent.getElementsByTagName('link')); };

/**
 *
 * @param {HtmlElement} parent
 * Gets all the link tags within given node
 */
var getAllScripts = function(parent) {return Array.prototype.slice.call(parent.getElementsByTagName('script')); }

/**
 * returns property value
 * from the supplied object
 */
var property = curry(function(key, obj){
    return obj[key];
})

/**
 * Gets href property value from
 * given node
 */
var extractHref = property('href');

/**
 * Gets src property value from
 * given node
 */
var extractSrc = property('src');

/**
 * Checks for any truthy value
 * returned by predicate applied
 * over array of items
 */
var some = curry(function(predicateFn, params){
    return (params || []).some(predicateFn);
})

/**
 *
 * @param {HtmlElement} node
 * @param {string} url
 * Validates if the link with given url
 * is present inside dom node
 */
var hasLinksWithMatchingUrl = curry(function(node, url) {
    return compose([
        some(compose([
            isStringMatch(url),
            extractHref
        ])),
        getAllLinks
    ])(node);
});

/**
 *
 * @param {HtmlElement} node
 * @param {string} url
 * Validates if the script with given url
 * is present inside dom node
 */
var hasScriptsWithMatchingUrl = curry(function(node, url) {
    return compose([
        some(compose([
            isStringMatch(url),
            extractSrc
        ])),
        getAllScripts
    ])(node);
});

/**
 * creats link tag
 */
var createLink = function(){ return document.createElement('link');};

/**
 * creats script tag
 */
var createScript = function() { return document.createElement('script');};


/**
 *
 * @param {string} url
 * Loads the supplied css url
 * if not already loaded
 */
var loadCssFile = function(url) {
    if(!isCssFile(url)){ throw 'Invalid CSS file!'; }
    //check if the css file is already loaded or not
    if(hasLinksWithMatchingUrl(document)(url)) { return; }
    var link = createLink();
    link.rel = 'stylesheet';
    link.type = 'text/css';
    link.media = 'all';
    link.href = url;
    document.head.appendChild(link);
};

var loadScript = function(url) {
    if(!isJsFile(url)){ throw 'Invalid JS file!'; }
    //check if the js file is already loaded or not
    return new Promise(function(resolve, reject) {
        if(hasScriptsWithMatchingUrl(document)(url)) { resolve();}
        var script = createScript();
        script.src = url;
        script.type = 'text/javascript';
        script.async = false;
        document.body.appendChild(script);
        script.onload = resolve
    });
};

var removeTrailingSlash = function(str) { return str.replace(/\/\s*$/g,''); }

var loadJsFile = function(url) {
    if(!isJsFile(url)){ throw "Invalid JS file!"; }
    return System.import(url);
};

var appendPublicPath = curry(function(publicPath, version, relUrl) {
    if(/^http(|s):\/\//.test(relUrl)){ return relUrl; }
    var version = version === '*' ? '' : (version + "/");
    return "{0}/{1}{2}".format(removeTrailingSlash((publicPath || '')),version, relUrl);
});

var getApplicationManifest = function(appName, appBaseUrl, version){
    var appBaseUrlWithoutSlash = removeTrailingSlash(appBaseUrl);
    
    return new Promise(function(resolve, reject){
        var manifestUrl = "{0}/app-manifest.json?v={1}".format(appBaseUrlWithoutSlash,new Date().valueOf());
        if(version !== "*"){
            manifestUrl = "{0}/{1}/app-manifest.json?v={2}".format(appBaseUrlWithoutSlash, version, new Date().valueOf());
        }

        fetch(manifestUrl)
            .then(function(response){ return response.json()})
            .then(function(cfg){
                __applicationManifests[appName] = cfg;
                resolve(cfg);
            });
    });
}

var importApp = function(appName) {
    var appBaseUrl = LogoLoader.clientConfigurations.microApps[appName]["baseUrl"];
    var version = LogoLoader.clientConfigurations.microApps[appName]["version"] || "*";
    return getApplicationManifest(appName, appBaseUrl, version).then(function(appCfg){
        if(!appCfg) { throw 'Application not registered!' }
        var version = appCfg['version'];
        var getFilePath = appendPublicPath(appBaseUrl, version);
        var entryJs = getFilePath(appCfg['dependencies']['entry']);
        var urls = appCfg['dependencies']['others'] || [];

        //check if there is any internal app dependencies to load
        Object.keys(appCfg['externalDependencies'] || {})
            .filter(function(k) { return appCfg['externalDependencies'][k].includes('dapp!')})
            .map(importApp);

        //load all css files
        urls.filter(isCssFile).map(compose([loadCssFile, getFilePath]));

        return new Promise(function(resolve, reject){
            var onDependenciesDownloadComplete = function(){
                //load entry js file
                var deferred =  loadJsFile(entryJs);
                return deferred.then(function(app){
                    resolve(app);
                })
                    .catch(function(err){
                        console.error(err);
                        throw new "Error while trying to load app {0}".format(appName);
                    });
            };
            //load script files
            Promise
                .all(urls.filter(isJsFile).map(compose([loadScript, getFilePath])))
                .then(onDependenciesDownloadComplete)
                //even if the dependencies are not loaded
                //its okay as they don't directly affect the app
                .catch(onDependenciesDownloadComplete);
        });
    })
};

Skilltron.app.AppImportHelper = {
    importApp: importApp
};
