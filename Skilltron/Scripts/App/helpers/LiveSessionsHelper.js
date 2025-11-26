Utils.namespace("Skilltron.app");

Skilltron.app.LiveSessionsHelper = (function () {
    var _liveBatches = [];
    var _apiSocketServerUrl = null;
    var _dbPointer = null;
    var _myBatches = [];
    var _onlineParticipants = [];
    var _apiSocketServerInstance = null;
    var _currentUserContext;
    var _appUser;
    var _activeSessions = []; // Collection that will be current at any point in time
    var _sessionIdtoWatch = 0;

    var _init = function (config, appUser) {
        config = config || {};
        _liveBatches = config.liveBatches || [];
        _myBatches = config.myBatches || [];
        _apiSocketServerUrl = config.apiSocketServerUrl || "";
        _dbPointer = appUser.dbPointer.toLowerCase();
        _appUser = appUser;
        _currentUserContext = config.userContext || Skilltron.app.AppHelper.UserContexts.STUDENT;
        //if (!config.isCorporate) {
        _bindEvents(config.isCorporate);
        //}
        _establishAPICommServerLink(config);
    };

    var _bindEvents = function (isCorporate) {
        if (Skilltron.model.User.isLearner(_currentUserContext)) {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:started", isCorporate ? Skilltron.view.LiveClassOperations.renderClassAlertForCorp : Skilltron.view.LiveClassOperations.renderClassAlert, this);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", Skilltron.view.LiveClassOperations.checkAndHideClassAlert);
            if (!isCorporate) {
                Skilltron.app.LiveSessionsHelper.bind("liveclass:blankallstatus", Skilltron.view.LiveClassOperations.showHideBlankAllAlert);
                Skilltron.app.LiveSessionsHelper.bind("liveclass:activityLaunched", Skilltron.view.LiveClassOperations.activityLaunched);
			} 
        }
    };

    var _getAppUser = function () {
        return _appUser;
    };
    var _getCurrentContext = function () {
        return _currentUserContext;
    };
    var _getSocketServiceInstance = function () {
       return _apiSocketServerInstance;
    };
    var _establishAPICommServerLink = function (config) {
        config = config || {};
        if (config.apiSocketServerUrl == "") {
            _apiSocketServerInstance = new Skilltron.app.RTSProviders.PubNubJS(config);
        }
        else {//if (config.RTSProviderType == 5000)
            _apiSocketServerInstance = new Skilltron.app.RTSProviders.SocketJS(config);
        }
        _apiSocketServerInstance.init();
    };
    var _updateOnlineParticpants = function (participants) {
      _onlineParticipants =   participants;
    };
    var _getOnlineParticipants = function () {
       return _onlineParticipants;
    };
    var _checkBlankedRooms = function () {
        _apiSocketServerInstance.emit('getBlankedBatches', { dbPointer: _dbPointer });
    };
    var _checkLiveSessionsK12 = function () {
        _apiSocketServerInstance.emit('checkAPISessions', { dbPointer: _dbPointer });
    };

    var _fetchPartipantInformation = function (sessionId, isStart) {
        _apiSocketServerInstance.fetchPartipantInformation(sessionId, isStart);
    };
    var _sendMessagetoBatch = function (batchId, message) {
        _apiSocketServerInstance.sendPublicMessage(message, {batchId:batchId}, Skilltron.model.SocketOperations.MESSAGE_TO_BATCH)
    };
    var _sendActivityLaunchMessageToParticipants = function (liveSessionId, message) {
        _apiSocketServerInstance.sendPublicMessage(message, {liveSessionId: liveSessionId}, Skilltron.model.SocketOperations.ACTIVITY_LAUNCH_MESSAGE);
    };
    var _sendLaunchSurveyMessageToParticipants = function (liveSessionId, message) {
        _apiSocketServerInstance.sendPublicMessage(message, {liveSessionId: liveSessionId}, Skilltron.model.SocketOperations.LAUNCH_SURVEY_TO_PARTICIPANTS);
    };
    var _sendActivitySubmissionMessage = function (batchId, message) {
        _apiSocketServerInstance.sendPublicMessage(message, {batchId:batchId}, Skilltron.model.SocketOperations.ACTIVITY_SUBMISSION_MESSAGE_FROM_BATCH);
    };
    var _sendActivitySubmissionMessageFromLearner =function (message) {
        _apiSocketServerInstance.sendPublicMessage(message, {}, Skilltron.model.SocketOperations.ACTIVITY_SUBMISSION_MESSAGE_FROM_LEARNER);
    };
    var _sendActivityCloseMessageToParticipants = function (liveSessionId, message) {
        _apiSocketServerInstance.sendPublicMessage(message, {liveSessionId: liveSessionId}, Skilltron.model.SocketOperations.ACTIVITY_CLOSE_BY_INSTRUCTOR);
    }
    var _launchFeedbackToBatch = function (message) {
        _apiSocketServerInstance.sendPublicMessage(message, {}, Skilltron.model.SocketOperations.LAUNCH_FEEDBACK_TO_BATCH);
    };

    var _blankAllStudents = function (batchId) {
        _apiSocketServerInstance.emit('blankunblankbatches', {
            dbPointer: _dbPointer,
            batchId: batchId,
            isBlanked: true
        });
    };

    var _unblankAllStudents = function (batchId) {
        _apiSocketServerInstance.emit('blankunblankbatches', {
            dbPointer: _dbPointer,
            batchId: batchId,
            isBlanked: false
        });
    };

    var _checkAndPushIntoActiveSessionsCollection = function (sessionInfo) {
        var existingSession = _activeSessions.find(function (session) {
            return session.liveSessionId === sessionInfo.liveSessionId;
        });
        if (!existingSession) {
            _activeSessions.push(sessionInfo);
        }
    };

    var _checkAndRemoveFromActiveSessionsCollection = function (sessionInfo) {
        var existingSession = _activeSessions.findAndRemove(function (session) {
            return session.liveSessionId === sessionInfo.liveSessionId;
        });
        if (existingSession) {
            console.log("Session with liveSessionId: {0}, has no longer active.".format(sessionInfo.liveSessionId));
        }
    };

    var _getActiveSessionForCourse = function (courseId) {
        if (_apiSocketServerInstance == null) {
            return null;
        }
        var activeSession = _apiSocketServerInstance.activeSessions.find(function (session) {
            return session.courseId === courseId;
        });
        return activeSession || null;
    };


    var _getAllActiveSessions = function () {
        if (_apiSocketServerInstance == null) {
            return [];
        }
        var allActiveSessions = [].concat(_apiSocketServerInstance.activeSessions);
        return allActiveSessions;
    };

    var _lookupLiveStudent = function (studentName) {
        _apiSocketServerInstance.lookupLiveStudent({ username: studentName, dbPointer: _dbPointer });
    };
    var _forceLogout = function(socketId) {
        _apiSocketServerInstance.forceLogout(socketId);
    };
    var SOCKET_OPEARATIONS = {
        REQUEST_PARTICIPANTINFO: 49,
        PARTICIPANT_INFO_RECEIVED: 50,
        SEND_JOINDETAILS: 52,
        LOOKUP_STUDENT: 82,
        MESSAGE_TO_BATCH: 1500,
        ACTIVITY_SUBMISSION_MESSAGE_FROM_BATCH: 1501
    };
    var _checkIfCurrentModuleInActiveSessions = function (moduleId) {
        var activeSessions = _getAllActiveSessions().map(function (activeSession) {
            return activeSession.liveSessionId;
        });

        if (activeSessions.includes(moduleId)) {
            return true;
        }
        return false;
    };

    return {
        init: _init,
        blankAllStudents: _blankAllStudents,
        unblankAllStudents: _unblankAllStudents,
        getAllActiveSessions: _getAllActiveSessions,
        getActiveSessionForCourse: _getActiveSessionForCourse,
        fetchPartipantInformation: _fetchPartipantInformation,
        lookupLiveStudent: _lookupLiveStudent,
        sendMessagetoBatch: _sendMessagetoBatch,
        sendLaunchSurveyMessageToParticipants:_sendLaunchSurveyMessageToParticipants,
        sendActivityLaunchMessageToParticipants:_sendActivityLaunchMessageToParticipants,
        sendActivitySubmissionMessage:_sendActivitySubmissionMessage,
        sendActivityCloseMessageToParticipants:_sendActivityCloseMessageToParticipants,
        sendActivitySubmissionMessageFromLearner:_sendActivitySubmissionMessageFromLearner,
        launchFeedbackToBatch:_launchFeedbackToBatch,
		getAppUser: _getAppUser,
        getCurrentContext: _getCurrentContext,
        forceLogout : _forceLogout,
        updateOnlineParticpants:_updateOnlineParticpants,
        getOnlineParticipants:_getOnlineParticipants,
        getSocketServerInstance:_getSocketServiceInstance,
        checkIfCurrentModuleInActiveSessions:_checkIfCurrentModuleInActiveSessions
	};

})();

Heuristix.observable.mixin(Skilltron.app.LiveSessionsHelper);

// Add any connectivity related events here
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:started"); // Fires with lessonId of live session
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:ended"); // Fires with lessonId of live session
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:moderateStart"); // Fires with lessonId of live session to moderate for skillmaster
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:moderateEnd"); // Fires with lessonId of live session  to moderate for skillmaster
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:blankallstatus"); // Fires with lessonId of live session
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:participantInformationReceived"); // Fires when a participant information received duringlive classs
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:userLoggedOut"); // Fires when a participant logged out from Live class
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:studentInfoReceived"); // Fires when a particular participant information received
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:activityLaunched"); // Fires when a activity is launched by teacher
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:activitySubmitted"); //Fires when a activity is submitted by learner/student

Skilltron.app.LiveSessionsHelper.addEvent("corpFlow:liveClassActivityLaunched"); //Fires when activity launched inside live class to the paritcipants
Skilltron.app.LiveSessionsHelper.addEvent("corpFlow:liveClassActivitySubmitted"); //Fires when activity submitted by participants to a instructor
Skilltron.app.LiveSessionsHelper.addEvent("corpFlow:liveClassActivityClosed"); //Fires when activity closed by instructor

Skilltron.app.LiveSessionsHelper.addEvent("liveclass:feedbackLaunched"); //Fires when launch a feedback by admin

Skilltron.app.LiveSessionsHelper.addEvent("liveclass:surveyLaunched"); //Fires when a survey is launched by instructor
Skilltron.app.LiveSessionsHelper.addEvent("liveclass:surveySubmitted");//Fires when a survey is submitted by participant
module.exports = Skilltron.app.LiveSessionsHelper;
