Utils.namespace("Skilltron.app.RTSProviders");

Skilltron.app.RTSProviders.SocketJS = (function () {
    var SocketJSClass = function (config) {
        this.liveBatches = config.liveBatches || [];
        this.dbPointer = Skilltron.app.LiveSessionsHelper.getAppUser().dbPointer.toLowerCase(); // Collection that will be current at any point in time
        this.myBatches = config.myBatches || [];
        this.apiSocketServerInstance = null;
        this.activeSessions = [];
        this.userContext = config.userContext || Skilltron.app.AppHelper.UserContexts.STUDENT;
        this.sessionIdtoWatch = 0;
        this.tr_messagepool = {};
        this.socketUrl = config.apiSocketServerUrl || "";
        this.sessionIdtoWatch = 0;
    };
    Utils.extend(SocketJSClass.prototype,
        {
            init: function () {
                console.log("init called");
                console.log(this.socketUrl);
                var isSecured = this.socketUrl.indexOf("wss:") !== -1;
                var manager = io.Manager(this.socketUrl, {
                    'forceNew': true,
                    'connect timeout': 1000,
                    secure: isSecured,
                    reconnectionAttempts: 6
                });
                this.apiSocketServerInstance = manager.socket('/');
                var me = this;
                //This will be fired when the socket server is successfully connected
                this.apiSocketServerInstance.on('connect', function () {
                    if (me.userContext !== Skilltron.app.AppHelper.UserContexts.TEACHER) {
                        me.checkLiveSessionsK12();
                        me.checkBlankedRooms();
                    }
                });
                this.apiSocketServerInstance.on('liveClassInfo', function (data) {
                    var sessionData = data.data;
                    //Check whether the session belongs to my session
                    if (me.myBatches.contains(sessionData.batchId)) {
                        var isSessionExistsAlready = me.liveBatches.find(function (a) {
                            return a.liveSessionId == sessionData.liveSessionId;
                        });
                        if (!isSessionExistsAlready) {
                            me.liveBatches.push({
                                batchId: sessionData.batchId,
                                lessonId: sessionData.lessonId,
                                courseId: sessionData.courseId,
                                liveSessionId: sessionData.liveSessionId
                            });
                        }
                    }
                });
                this.apiSocketServerInstance.on('APIsessionsActive', function (data) {
                    var activeSessions = data.data;
                    var singleSession;
                    var liveSessionId;
                    var activeAPISessions = [];
                    for (var s = 0, sLen = activeSessions.length; s < sLen; s++) {
                        singleSession = activeSessions[s];
                        if (singleSession.clientShortName.toLowerCase() === me.dbPointer.toLowerCase()) {
                            liveSessionId = singleSession.sessionId;
                            if (Skilltron.model.User.isAdministrator(me.userContext) || me.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                                // push to activeAPISessions, which will be local array of session object for Admin
                                singleSession.liveSessionId = liveSessionId;
                                activeAPISessions.push(singleSession);
                                continue;
                            }
                            //Below line will check whther the live sessions belongs to the student's batch
                            var isthisMySession = me.liveBatches.find(function (a) {
                                return a.liveSessionId === liveSessionId;
                            });
                            if (isthisMySession) {
                                activeAPISessions.push(isthisMySession);
                                me._checkAndPushIntoActiveSessionsCollection(isthisMySession);
                            }
                        }
                    }
                    Skilltron.app.LiveSessionsHelper.fire("liveclass:started", activeAPISessions);
                });
                this.apiSocketServerInstance.on('output', function (data) {
                    me._parseData(data);
                });
                this.apiSocketServerInstance.on('newLiveClass', function (data) {
                    var session = data.session;
                    var liveSessionId = session.sessionId;
                    if (session.clientShortName.toLowerCase() === me.dbPointer.toLowerCase()) {
                        if (Skilltron.model.User.isAdministrator(me.userContext) || Skilltron.model.User.isTeacher(me.userContext)) {
                            session.liveSessionId = liveSessionId;
                            // fire a event with the newly started live session object
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:started", [session]);
                            return;
                        }
                        //below code will check whether the session belongs to the student's batch and fire the event if required.
                        var isthisMySession = me.liveBatches.find(function (a) {
                            return a.liveSessionId === liveSessionId;
                        });
                        if (isthisMySession) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:started", [isthisMySession]);
                            me._checkAndPushIntoActiveSessionsCollection(isthisMySession);
                        }
                    }
                });
                this.apiSocketServerInstance.on('blankAll', function (data) {
                    var blankData = data.data;
                    if (blankData.dbPointer.toLowerCase() !== me.dbPointer.toLowerCase()) {
                        return;
                    }
                    if (me.myBatches.contains(blankData.batchId)) {
                        if (blankData.isBlanked) {
                            console.log("Fire event for blank with batch id" + [blankData.batchId]);
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:blankallstatus", true);
                        } else {
                            console.log("Fire event for un blank with batch id" + [blankData.batchId]);
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:blankallstatus", false);
                        }
                    }
                });
                this.apiSocketServerInstance.on('blankedBatches', function (data) {
                    var blankedBatches = data.data;
                    var myBlankedBatches = [];
                    for (var b = 0, bLen = blankedBatches.length; b < bLen; b++) {
                        if (me.myBatches.contains(blankedBatches[b])) {
                            myBlankedBatches.push(blankedBatches[b]);
                        }
                    }
                    if (myBlankedBatches.length > 0) {
                        console.log("fire event for blank with list of batch ids here " + myBlankedBatches);
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:blankallstatus", true);
                    }
                });
                this.apiSocketServerInstance.on('studentInfo', function (studentDetail) {
                    studentDetail = studentDetail.data;
                    if (studentDetail.length === 0) {
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:studentInfoReceived", null);
                    } else {
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:studentInfoReceived", studentDetail[0]);
                    }

                });
                this.apiSocketServerInstance.on('liveClassRemoved', function (data) {
                    if (!data.data || !data.data.session) {
                        return;
                    }
                    var session = data.data.session;
                    if (session.clientShortName.toLowerCase() === me.dbPointer.toLowerCase()) {
                        //Check whether this is my Live Class
                        var liveSessionId = session.sessionId;
                        session.liveSessionId = liveSessionId;
                        if (Skilltron.model.User.isAdministrator(me.userContext) ||
                            Skilltron.model.User.isTeacher(me.userContext)) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:ended", [{ liveSessionId:liveSessionId }]);
                            return;
                        }

                        var isThisMySession = me.liveBatches.find(function (a) {
                            return a.liveSessionId == liveSessionId;
                        });
                        if (isThisMySession) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:ended", [isThisMySession]);
                            me._checkAndRemoveFromActiveSessionsCollection(isThisMySession);
                        }
                    }
                });

                this.apiSocketServerInstance.on('userLoggedOut', function (socketData) {
                    if (socketData.data.clientShortName.toLowerCase() !== me.dbPointer.toLowerCase()) {
                        return;
                    }
                    Skilltron.app.LiveSessionsHelper.fire("liveclass:userLoggedOut", {
                        socketId: socketData.source,
                        userName: socketData.data.userName
                    });
                });
            },
            checkBlankedRooms: function () {
                this.apiSocketServerInstance.emit('getBlankedBatches', { dbPointer: this.dbPointer });
            },
            checkLiveSessionsK12: function () {
                this.apiSocketServerInstance.emit('checkAPISessions', { dbPointer: this.dbPointer });
            },
            sendPublicMessage:function(message, options, action){
                var datatoSend = {
                    user: { clientShortName: this.dbPointer },
                    action:action,
                    message : message
                }
                datatoSend = Utils.extendIf(datatoSend, options);
                this.apiSocketServerInstance.emit('broadcastToEveryOne', {
                    data: datatoSend
                });
            },

            fetchPartipantInformation: function (sessionId, isStart) {
                if (isStart) {
                    this.sessionIdtoWatch = sessionId;
                } else {
                    this.sessionIdtoWatch = 0;
                }
                this.apiSocketServerInstance.emit('broadcastToChannel', {
                    channelId: String.format("{0}{1}", sessionId, this.dbPointer.toLowerCase()),
                    data: { action: this.SOCKET_OPEARATIONS.REQUEST_PARTICIPANTINFO, isStart: isStart }
                });
            },
            _checkAndPushIntoActiveSessionsCollection: function (sessionInfo) {
                var existingSession = this.activeSessions.find(function (session) {
                    return session.liveSessionId === sessionInfo.liveSessionId;
                });
                if (!existingSession) {
                    this.activeSessions.push(sessionInfo);
                }
            },
            _checkAndRemoveFromActiveSessionsCollection: function (sessionInfo) {
                var existingSession = this.activeSessions.findAndRemove(function (session) {
                    return session.liveSessionId === sessionInfo.liveSessionId;
                });
                if (existingSession) {
                    console.log("Session with liveSessionId: {0}, has no longer active.".format(sessionInfo.liveSessionId));
                }
            },
            _parseData: function (socketData) {
                if (!socketData.data) return;
                if (socketData.data.user && socketData.data.user.clientShortName.toLowerCase() !== this.dbPointer.toLowerCase()) {
                    return;
                }
                var recdMsg = socketData.data;
                var action = parseInt(recdMsg.action);
                switch (action) {
                    case this.SOCKET_OPEARATIONS.PARTICIPANT_INFO_RECEIVED: // Participant Information Received
                        var participantData = recdMsg.stats;
                        participantData.socketId = socketData.source;
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:participantInformationReceived", participantData);
                        break;
                    case this.SOCKET_OPEARATIONS.SEND_JOINDETAILS: // New user login detected
                        if (recdMsg.sessionId === this.sessionIdtoWatch) {
                            this.apiSocketServerInstance.emit('sendToIndividual', {
                                userId: socketData.source,
                                data: { action: SOCKET_OPEARATIONS.REQUEST_PARTICIPANTINFO, isStart: true }
                            }); // Request detail of the newly logged in User
                        }
                        break;
                    case this.SOCKET_OPEARATIONS.MESSAGE_TO_BATCH:
                        var batchId = recdMsg.batchId;
                        if (this.myBatches.contains(batchId)) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:activityLaunched", recdMsg.message);
                        }
                        break;
                    case this.SOCKET_OPEARATIONS.LAUNCH_FEEDBACK_TO_BATCH:
                        var message = recdMsg.message;
                        if(Skilltron.model.User.isLearner(this.userContext) && this.activeSessions.length > 0 && this.myBatches.contains(message.message.batchId)){
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:feedbackLaunched", message.message);
                        }
                        break;
                    case this.SOCKET_OPEARATIONS.ACTIVITY_SUBMISSION_MESSAGE_FROM_BATCH:
                        var batchId = recdMsg.batchId;
                        if(Skilltron.model.User.isTeacher(this.userContext) && this.myBatches.contains(batchId)){
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:activitySubmitted", recdMsg.message);
                        }
                        break;
                    default:
                        break;
                }
            },
            SOCKET_OPEARATIONS: {
                REQUEST_PARTICIPANTINFO: 49,
                PARTICIPANT_INFO_RECEIVED: 50,
                SEND_JOINDETAILS: 52,
                FORCELOGOUT: 54,
                LOOKUP_STUDENT: 82,
                STUDENT_INFORMATION: 83,
                MESSAGE_TO_BATCH: 1500,
                ACTIVITY_SUBMISSION_MESSAGE_FROM_BATCH: 1501,
                LAUNCH_FEEDBACK_TO_BATCH: 1502,
                ACTIVITY_LAUNCH_MESSAGE:1503,
                ACTIVITY_SUBMISSION_MESSAGE_FROM_LEARNER:1504,
                LAUNCH_FEEDBACK_TO_BATCH:1505
            }

        });
    return SocketJSClass;
})();

module.exports = Skilltron.app.RTSProviders.SocketJS;
 

       