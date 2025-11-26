Utils.namespace("Skilltron.app.RTSProviders");

Skilltron.app.RTSProviders.PubNubJSV1 = (function (parentClass) {
    var PubNubClassV1 = function (config) {
        parentClass.call(this, config);
        this.liveBatches = config.liveBatches || [];
        this.dbPointer = Skilltron.app.LiveSessionsHelper.getAppUser().dbPointer.toLowerCase(); // Collection that will be current at any point in time
        this.myBatches = config.myBatches || [];
        this.userContext = config.userContext || Skilltron.app.AppHelper.UserContexts.STUDENT;
        this.sessionIdtoWatch = 0;
        this.messageEventHandlers.push(Utils.bindFunction(this.parseSocketMessages, this));

    };
    Utils.extendClass(parentClass, PubNubClassV1);
    Utils.extend(PubNubClassV1.prototype, {
        subscribetoV1Channel: function () {
            this.apiSocketServerInstance.subscribe({
                channels: [this.dbPointer.toLowerCase()],
                withPresence: false
            });
            this.apiSocketServerInstance.subscribe({
                channels: [this.apiSocketServerInstance.getUUID()],
                withPresence: false
            });

            this.checkLiveSessions();
        },
        unsubscribeToV1Channel: function () {
            this.apiSocketServerInstance.unsubscribe({
                channels: [this.dbPointer.toLowerCase()]
            });
            this.apiSocketServerInstance.unsubscribe({
                channels: [this.apiSocketServerInstance.getUUID()]
            });
        },
        forceLogout: function (socketId) {
            var publishConfig = {
                channel: socketId,
                storeInHistory: false,
                message: {action: Skilltron.model.SocketOperations.FORCELOGOUT}
            };
            this.apiSocketServerInstance.publish(publishConfig,
                function (status, response) {
                    console.log(status, response);
                });
        },
        lookupLiveStudent: function (detail) {
            var studentName = detail.dbPointer.toLowerCase() + detail.username;
            var regexString = "\\d+{0}".format(detail.dbPointer.toLowerCase());
            var that = this;
            this.apiSocketServerInstance.whereNow(
                {
                    uuid: studentName
                },
                function (status, response) {
                    var channels = response.channels;
                    if (channels.length == 0) {
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:studentInfoReceived", null);
                    } else {
                        var isFound = false;
                        for (var c = 0, cLen = channels.length; c < cLen; c++) {
                            var channel = channels[c];
                            if (channel.match(new RegExp(regexString))) {
                                isFound = true;
                            }
                        }
                        if (isFound) {
                            var publishConfig = {
                                channel: studentName,
                                storeInHistory: false,
                                message: {action: Skilltron.model.SocketOperations.LOOKUP_STUDENT}
                            };
                            that.apiSocketServerInstance.publish(publishConfig,
                                function (status, response) {
                                    console.log(status, response);
                                });
                        } else {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:studentInfoReceived", null);
                        }
                    }
                }
            );
        },

        checkLiveSessions: function () {
            var publishConfig = {
                channel: this.dbPointer.toLowerCase() + "instructor",
                storeInHistory: false,
                message: {isSessionLive: true}
            };
            this.apiSocketServerInstance.publish(publishConfig,
                function (status, response) {
                    console.log(status, response);
                });
        },
        getModuleIdFromSessionId: function (sessionId) {
            return new Promise(function (fulfill, reject) {
                var getModuleDetailOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/getModuleIdFromLessonId?moduleLessonId={0}".format(sessionId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        if (data) {
                            fulfill(JSON.parse(data));
                        }
                        else {
                            reject();
                        }
                    }
                });
                getModuleDetailOperation.submitRequest({
                    errorHandler: function () {
                        reject();
                    }
                });
            });
        },
        fireEvent: function (eventName, data, sessionId, endEvent) {
            var me = this;
            this.getModuleIdFromSessionId(sessionId).then(function (moduleId) {
                var dataToTrigger = Object.assign({}, data);
                dataToTrigger.liveSessionId = moduleId;
                if (endEvent) {
                    me.checkAndRemoveFromActiveSessionsCollection(dataToTrigger);
                }
                else {
                    me.checkAndPushIntoActiveSessionsCollection(dataToTrigger);
                }
                Skilltron.app.LiveSessionsHelper.fire(eventName, [dataToTrigger]);
            })

        },
        parseSocketMessages: function (recdMsg) {
            var content = recdMsg.message;
            var me = this;
            if (content.action) {
                switch (content.action) {
                    case Skilltron.model.SocketOperations.JOIN_SESSION:
                        var session = content.session;
                        if (Skilltron.model.User.isAdministrator(this.userContext)) {
                            this.fireEvent("liveclass:started", {
                                liveSessionId: session.id,
                                displayName: session.displayName,
                                userName: session.userName
                            }, session.id);
                            return;
                        }
                        var isthisMySession = this.liveBatches.find(function (a) {
                            return a.liveSessionId === session.id;
                        });
                        if (isthisMySession) {
                            this.fireEvent("liveclass:started", isthisMySession, session.id);
                        }
                        if (!isthisMySession && Skilltron.model.User.isTeacher(this.userContext)) {
                            this.fireEvent("liveclass:moderateStart", {
                                liveSessionId: session.id,
                                displayName: session.displayName,
                                userName: session.userName
                            }, session.id);
                        }
                        break;

                    case Skilltron.model.SocketOperations.LAUNCH_SURVEY_TO_PARTICIPANTS:
                        var liveSessionId = content.liveSessionId;
                        this.getModuleIdFromSessionId(liveSessionId).then(function (moduleId) {
                            if (me._isLiveSessionActive(moduleId)) {
                                Skilltron.app.LiveSessionsHelper.fire("liveclass:surveyLaunched", content);
                            }
                        });

                        break;
                    case Skilltron.model.SocketOperations.SEND_JOINDETAILS:
                        if (content.sessionId === this.sessionIdtoWatch) {
                            var publishConfig = {
                                channel: recdMsg.source,
                                storeInHistory: false,
                                message: {
                                    action: Skilltron.model.SocketOperations.REQUEST_PARTICIPANTINFO,
                                    isStart: true
                                }
                            };
                            this.apiSocketServerInstance.publish(publishConfig,
                                function (status, response) {
                                    console.log(status, response);
                                });
                        }
                        break;
                    case Skilltron.model.SocketOperations.STUDENT_INFORMATION:
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:studentInfoReceived", recdMsg.message);
                        break;
                    case Skilltron.model.SocketOperations.REQUEST_PARTICIPANTINFO:
                        console.log("49", content);
                        break;
                    case Skilltron.model.SocketOperations.PARTICIPANT_INFO_RECEIVED:
                        var participantData = content.stats;
                        participantData.socketId = recdMsg.source;
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:participantInformationReceived", participantData);
                        break;
                    case Skilltron.model.SocketOperations.MESSAGE_TO_BATCH:
                        var batchId = recdMsg.batchId;
                        if (this.myBatches.contains(batchId)) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:activityLaunched", recdMsg.message);
                        }
                        break;
                    case Skilltron.model.SocketOperations.ACTIVITY_SUBMISSION_MESSAGE_FROM_BATCH:
                        var batchId = recdMsg.batchId;
                        if (Skilltron.model.User.isTeacher(this.userContext) && this.myBatches.contains(batchId)) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:activitySubmitted", recdMsg.message);
                        }
                        break;
                    case Skilltron.model.SocketOperations.LAUNCH_FEEDBACK_TO_BATCH:
                        var message = recdMsg.message;
                        if (Skilltron.model.User.isLearner(this.userContext) && this.activeSessions.length > 0 && this.myBatches.contains(message.message.batchId)) {
                            Skilltron.app.LiveSessionsHelper.fire("liveclass:feedbackLaunched", message.message);
                        }
                        break;
                    case Skilltron.model.SocketOperations.END_SESSION:
                        var liveSessionId = content.sessionId;
                        if (Skilltron.model.User.isAdministrator(this.userContext)) {
                            this.fireEvent("liveclass:ended", {liveSessionId: liveSessionId}, liveSessionId)
                            return;
                        }
                        var isThisMySession = this.liveBatches.find(function (a) {
                            return a.liveSessionId == liveSessionId;
                        });
                        if (isThisMySession) {
                            this.fireEvent("liveclass:ended", isThisMySession, liveSessionId, true)
                        }
                        if (!isthisMySession && Skilltron.model.User.isTeacher(this.userContext)) {
                            this.fireEvent("liveclass:moderateEnd", {liveSessionId: liveSessionId}, liveSessionId, true)
                        }
                        break;
                    case Skilltron.model.SocketOperations.ACTIVITY_SUBMISSION_MESSAGE_FROM_LEARNER:
                        var liveSessionId = recdMsg.message.message.liveSessionId;
                        if (Skilltron.model.User.isTeacher(this.userContext) && liveSessionId == Skilltron.app.AppHelper.getLiveSessionId()
                            && Skilltron.app.AppHelper.learnerInsideLiveClass()) {
                            Skilltron.app.LiveSessionsHelper.fire("corpFlow:liveClassActivitySubmitted", recdMsg.message);
                        }
                        break;
                    case Skilltron.model.SocketOperations.ACTIVITY_LAUNCH_MESSAGE:
                        var liveSessionId = recdMsg.message.liveSessionId;


                            var isThisMySession = this.liveBatches.find(function (a) {
                                return a.liveSessionId == liveSessionId;
                            });
                            if(isThisMySession){
                                this.getModuleIdFromSessionId(liveSessionId).then(function (moduleId) {
                                    if ( me._isLiveSessionActive(moduleId)) { //This will take care of livesession joined by participant
                                        Skilltron.app.LiveSessionsHelper.fire("corpFlow:liveClassActivityLaunched", recdMsg.message.message);
                                    }
                                });
                            }

                        break;
                    case Skilltron.model.SocketOperations.ACTIVITY_CLOSE_BY_INSTRUCTOR:
                        var liveSessionId = recdMsg.message.liveSessionId;

                            var isThisMySession = this.liveBatches.find(function (a) {
                                return a.liveSessionId == liveSessionId;
                            });
                            if(isThisMySession){
                                this.getModuleIdFromSessionId(liveSessionId).then(function (moduleId) {
                                    if ( me._isLiveSessionActive(moduleId)) {//This will take care of livesession joined by participant
                                        Skilltron.app.LiveSessionsHelper.fire("corpFlow:liveClassActivityClosed", recdMsg.message.message);
                                    }
                                });
                            }
                        break;
                    default:
                        console.log("Not handled ", content.action);
                }
            }
        },
        _isLiveSessionActive: function (sessionId) {
            var existingSession = this.activeSessions.find(function (session) {
                return session.liveSessionId === sessionId;
            });
            if (existingSession) {
                return true;
            }
        },


        sendPublicMessage: function (message, options, action) {
            var datatoSend = {
                user: {clientShortName: this.dbPointer},
                action: action,
                message: message
            }
            datatoSend = Utils.extendIf(datatoSend, options);
            var publishConfig = {
                channel: this.dbPointer,
                storeInHistory: false,
                message: datatoSend
            };

            this.apiSocketServerInstance.publish(publishConfig,
                function (status, response) {
                    console.log(status, response);
                });
        },

        fetchPartipantInformation: function (sessionId, isStart) {
            var channeId = "disprzlive." + this.dbPointer + sessionId;
            if (isStart) {
                this.sessionIdtoWatch = sessionId;
                this.apiSocketServerInstance.subscribe({
                    channels: [channeId],
                    withPresence: true
                });
            } else {
                this.sessionIdtoWatch = 0;
                this.apiSocketServerInstance.unsubscribe({
                    channels: [channeId]
                });
            }
            var publishConfig = {
                channel: channeId,
                storeInHistory: false,
                message: {action: Skilltron.model.SocketOperations.REQUEST_PARTICIPANTINFO, isStart: isStart}
            };
            this.apiSocketServerInstance.publish(publishConfig,
                function (status, response) {
                    console.log(status, response);
                });
        }

    });
    return PubNubClassV1;
})(Skilltron.app.RTSProviders.PubNubJSV2);

module.exports = Skilltron.app.RTSProviders.PubNubJSV1;