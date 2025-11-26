/**
 * This file is required for webpack to load the
 * remote entries if they are part of eager shared module.
 * Basically we're creating an async chunk here.
 *
 * Do not remove it
 */

/**
 * Setting this because on webpack.config.js the `ExternalTemplateRemotesPlugin`
 * doesn't current support multiple `[]` brackets` in the remotes object config
 */
window.disprzComponentsEntryUrl = LogoLoader.getLogoConfig().federatedRemotes['@disprz/components'].url;
window.reactLibraryEntryUrl = process.env.NODE_ENV === "development" ?
    LogoLoader.getLogoConfig().federatedRemotes['react-library'].devUrl : LogoLoader.getLogoConfig().federatedRemotes['react-library'].url;


require("./main");
