/**
 * This file contains components that are common for both Login and Post Login
 */


/**
 * Base Modules
 */
window.React = require("react");
window.ReactDOM = require("react-dom");
window.ReactMiniRouter = require("react-mini-router");
window.RouterMixin = ReactMiniRouter.RouterMixin;

window.io = require("socket.io-client");
window.moment = require("moment");
window.DOMPurify =  require("dompurify");
require('moment/min/locales');

window.SelectControl = require("react-select").default; // https://github.com/JedWatson/react-select
window.Virtualized = require("react-virtualized");
window.Creatable = require("react-select").Creatable;
window.svg4everybody = require("svg4everybody"); // https://github.com/jonathantneal/svg4everybody (to fix SVG rendering on IE11)

window.$ = window.jQuery = require("jquery");

//Crypto Library
window.CryptoJS = require("crypto-js");


window.Scrollbars = require("../App/components/CustomScrollbars");

// App Base
require("../Libraries/compiled/core-utils-all.js");
require("../App/helpers/StaticDataHelper");
window.F = require("../App/helpers/SimpleFileHelper");
window.I = require("../App/helpers/ImageServiceHelper");
window.S = require("../App/AppHelper");
window.N = require("../App/helpers/NativeAppHelper");
window.C = require("../App/helpers/ConnectivityHelper");
window.T = require("../App/helpers/TerminologyHelper");
window.V = require("../App/model/enum/AppViewTypes");
require("../App/helpers/EncryptionHelper");
require("../App/helpers/SearchHelper");
require("../App/helpers/MicroAppHelper")
require("../App/helpers/DateHelper");

require("../App/NetworkListener");
require("../App/OfflinePersistanceManager");
require("../App/model/localization/Languages")

/**
 * Mixins
 */
require("../App/components/mixins/DataFetchAndDisplayMixin.js");
require("../App/components/mixins/RequestChangeMixin");

/**
 * Enums
 */
require("../App/model/enum/ChunkName");
require("../App/model/enum/FederatedMicroFrontendName");
require("../App/model/enum/SocketOperations");
require("../App/model/enum/ApplicationSettingTypes");
require("../App/model/enum/ChatProviderTypes");
require("../App/model/enum/OverrideFileExtensions");
require("../App/model/enum/EncryptionKey");

/**
 * Components
 */
require("../App/components/AppButton.js");
require("../App/components/AppIcon.js");
require("../App/components/LoadingMask.js");
require("../App/components/inputcontrols/InputWithIcon");
require("../App/components/inputcontrols/Checkbox");

require("../App/overrides/Connector_Override.js");

/**
 * Models
 */
require("../App/model/user/User.js");
require("../App/model/user/CorpUser.js");
require("../App/model/user/K12User.js");
require("../App/model/user/LocalUserPreference.js");
require("../App/model/skill/PlatformModuleConfiguration");

require("../App/model/enum/MOOCPartners");

window.PubNub = require("../Libraries/pubnub/pubnub.4.21.6.min");

require("../App/RTSProviders/PubNubJSV2");
require("../App/RTSProviders/PubNubJSV1");
require("../App/RTSProviders/PubNubJS");
require("../App/RTSProviders/SocketJS");

require("../App/helpers/LiveSessionsHelper");

require("../App/components/widgets/LocalizedOverlay");
require("../App/components/CorporateUserConfirmationAlert");
require("../App/views/course/LiveClassOperations");

// Unauthorized view
require("../App/views/UserUnauthorizedView");

// Mobile Only
require("../App/components/widgets/SlickImage");
require("../App/views/AppOnlyWarningView");

//copy-to-clipboard
window.copyToClipboard = require("copy-to-clipboard");

require("../App/components/widgets/EmptyDataView.js");


require("../App/AppRouteDefinitions");
require("../App/AppContainer");
require("../App/views/SignInProviderHelper");



// Loading a new chunk
import("./non-critical-chunk")
