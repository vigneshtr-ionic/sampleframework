Utils.namespace("Heuristix");

Heuristix.CoreConnector = (function () {
    var classtypes = {}; // Callers of CoreConnector.registerType() will populate this object

    return {
        registerType: function (type, constructorFn) {
            type = '' + type;
            classtypes[type] = constructorFn;
        },
        create: function (config) {
            var type = '' + config.type,
                constructorFn = classtypes[type];
            if (!type) {
                throw "config object for the CoreConnector.create() function should have a 'type' property.";
            }
            if (!constructorFn) {
                throw "No constructor regsitered for " + type;
            }
            return new constructorFn(config);
        },

        getActiveRenderSurface: function () { // Should return a legitimate instance of Heuristix.RenderSurface
            throw "Platform consumer should provide a valid implemetation for getActiveRenderSurface()";
        },

        getOffScreenRenderSurface: function () { // Should return a legitimate instance of Heuristix.OffscreenRenderSurface
            throw "Platform consumer should provide a valid implemetation for getOffScreenRenderSurface()";
        },

        getActiveCanvasListener: function () { // Should return a legitimate instance of Heuristix.WhiteBoardCanvasListener
            throw "Platform consumer should provide a valid implemetation for getCanvasListener()";
        },

        getContentObjectsContainer: function () { // Should return a legitimate instance of Heuristix.OffscreenRenderSurface
            throw "Platform consumer should provide a valid implemetation for getContentObjectsContainer(). The ContentObjectsContainer is the " +
            "reference to a HTMLElement (DIV) that will contain all document and image objects.";
        },

        getSocketInstance: function () { // Should return a legitimate instance of Heuristix.Socket
            throw "Platform consumer should provide a valid implemetation for getSocketInstance(). Note: If you application does use socket, implement an function that returns null.";
        },

        getCurrentUser: function () { // Should return a legitimate instance of Heuristix.model.User
            throw "Platform consumer should provide a valid implemetation for getCurrentUser()";
        },

        getCurrentLocale: function () { // Should return a legitimate instance of Heuristix.model.Locale
            throw "Platform consumer should provide a valid implemetation for getCurrentLocale()";
        },

        getCurrentLesson: function () { // Should return a legitimate instance of Heuristix.model.Lesson
            throw "Platform consumer should provide a valid implemetation for getCurrentLesson()";
        },

        getCurrentSession: function () { // Should return a legitimate instance of Heuristix.model.Session
            throw "Platform consumer should provide a valid implemetation for getCurrentSession()";
        },

        getAPIUrl: function (apiType) { // Should return a legitimate URL String
            throw "Platform consumer should provide a valid implemetation for getAPIUrl()";
        },

        getCurrentAssignment: function () { // Should return a legitimate instance of Heuristix.feature.Assignment
            throw "Platform consumer should provide a valid implemetation for getCurrentAssignment()";
        },

        getCurrentQuiz: function () { // Should return a legitimate instance of Heuristix.feature.Quiz
            throw "Platform consumer should provide a valid implemetation for getCurrentQuiz()";
        },

        getCurrentGroupWork: function () { // Should return a legitimate instance of Heuristix.feature.GroupWork
            throw "Platform consumer should provide a valid implemetation for getCurrentGroupWork()";
        },

        programmaticToolSet: function (tool) {
            throw "Platform consumer should provide a valid implemetation for programmaticToolSet()";
        },

        programmaticToolUnSet: function (tool) {
            throw "Platform consumer should provide a valid implemetation for programmaticToolUnSet()";
        },

        addRemoveFloatingMenu: function (referenceMenu) {
            throw "Platform consumer should provide a valid implemetation for addRemoveFloatingMenu()";
        },

        removefromTeacherArchive: function (commonCollection) {
            throw "Platform consumer should provide a valid implemetation for removefromTeacherArchive()";
        },

        canSave: function () {
            throw "Platform consumer should provide a valid implemetation for canSave()";
        },

        removeFromArchCollection: function (removedObjects) {
            throw "Platform consumer should provide a valid implemetation for removeFromArchCollection()";
        },

        getAutoBroadcastSetting: function () {
            throw "Platform consumer should provide a valid implemetation for getAutoBroadcastSetting()";
        },

        getLiveVideoPlayback: function () {
            throw "Platform consumer should provide a valid implemetation for getLiveVideoPlayback()";
        },

        refreshPage: function () {
            throw "Platform consumer should provide a valid implementation for refreshPage()";
        },

        getContentuRL: function (url, id) {
            throw "Platform consumer should provide a valid implementation for getContentuRL()";
        },

        addDebugLog: function (message) {
            throw "Platform consumer should provide a valid implementation for addDebugLog()";
        },

        saveDebugLog: function () {
            throw "Platform consumer should provide a valid implementation for saveDebugLog()";
        },

        getOnlineParticipantCount: function () {
            throw "Platform consumer should provide a valid implementation for getOnlineParticipantCount()";
        },

        getBaseURL: function () {
            throw "Platform consumer should provide a valid implementation for getBaseURL()";
        },

        isActivityAllowedOffline: function () {
            return true;
            // Platform Consumer can override
        },

        //Should return an instance of Heuristix.ui.notification.LoadingMask
        getDefaultLoadingMask: function () {
            return null;
        },

        getOfflineContentHtml: function (config) {
            throw "Platform consumer should provide a valid implementation for getOfflineContentHtml()";
        },

        isNavigatorOnline: function () {
            // return false;
            if (window.location.host == "localhost")
                return true;
            return navigator.onLine;
        },

        checkAppVersion: function () {
            //utility code for checking the app version for the native apps. This will be implemented by the native apps.
            return true;
        },

        // Utility to retrieve the session identifier for the user's current authenticated session
        getStateID: function () {
            throw "Platform consumer should provide a valid implementation for getStateID()";
        },

        // Utility to retrieve the session identifier for the user's current authenticated session
        checkServerAccess: function (accessibleCallback, notAccessibleCallback) {
            throw "Platform consumer should provide a valid implementation for checkServerAccess()";
        },

        retrievePersistedDataForUser: function (userName, key) {
            throw "Platform consumer should provide a valid implementation for retrievePersistedData() for Offline Access";
        },

        persistDataForUser: function (userName, key, value) {
            throw "Platform consumer should provide a valid implementation for persistData() for Offline Access";
        },

        logData: function (jsonData) {
            throw "Platform consumer should provide a valid implementation for logData() for Logging purposes";
        },

        getWebBaseURL: function () {
            throw "Platform consumer should provide a valid implementation for getWebBaseURL()";
        }
    }

}());

module.exports = Heuristix.CoreConnector;
