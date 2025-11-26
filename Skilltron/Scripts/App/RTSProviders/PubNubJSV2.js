Utils.namespace("Skilltron.app.RTSProviders");

Skilltron.app.RTSProviders.PubNubJSV2 = (function () {
    var PubNubClassV2 = function (config) {
        this.filterLiveV2UpcomingSessions(config);
        this.messageEventHandlers.push(Utils.bindFunction(this.handleSocketMessages, this));
    }
    Utils.extend(PubNubClassV2.prototype, {
        filterLiveV2UpcomingSessions: function (config) {
            var upcomingSessions = [];
            if (config.upcomingSessions) {
                config.upcomingSessions.forEach(function (sessions) {
                    if (sessions.providerId === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2) {
                        upcomingSessions = sessions.upcomingSessionIds;
                    }
                })
            }
            this.upcomingSessions = upcomingSessions;
        },
        subscribeToV2Channel: function () {
            if (this.upcomingSessions && this.upcomingSessions.length > 0) {
                this.apiSocketServerInstance.subscribe({
                    channels: this.upcomingSessions,
                    withPresence: false
                });
            }
            var me = this;
            this.getOnGoingLiveSessions().then(function (sessionIds) {
                if (sessionIds.length > 0) {
                    me.triggerJoinV2Session(sessionIds[0]);
                }
            })
        },
        unsubscribeToV2Channel: function () {
            this.apiSocketServerInstance.unsubscribe({
                channels: this.upcomingSessions
            });
        },
        checkLiveSessionsForV2: function () {
            var me = this;
            this.getOnGoingLiveSessions().then(function (sessionIds) {
                if (sessionIds.length > 0) {
                    sessionIds.forEach(function (sessionId) {
                        me.triggerJoinV2Session(sessionIds);
                    })
                }
            })
        },
        sendMessageV2: function (message, action) {
            let sessionId = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_SESSION_ID)
            if (!sessionId) {
                return null
            }
            var datatoSend = {
                action: action,
                message: message
            }
            var publishConfig = {
                channel: `DisprzLive.${sessionId}`,
                message: datatoSend
            };

            this.apiSocketServerInstance.publish(publishConfig,
                function (status, response) {
                    console.log(status, response);
                });
        },
        getOnGoingLiveSessions: function () {
            var me = this;
            return new Promise(function (fullfill, reject) {
                if (me.upcomingSessions.length > 0) {
                    me.apiSocketServerInstance.hereNow({
                        channels: me.upcomingSessions,
                        includeState: true
                    }, function (status, response) {
                        if (!status.error) {
                            var sessionIds = [];
                            for (var channel in response.channels) {
                                var currentChannel = response.channels[channel];
                                currentChannel.occupants.forEach(function (occupent) {
                                    if (occupent.state && occupent.state.isInstructor) {
                                        sessionIds.push({
                                            sessionId: currentChannel.name,
                                            entityType: occupent.state.entityType,
                                            sessionName: occupent.state.sessionName
                                        });
                                    }
                                })
                            }
                            fullfill(sessionIds);
                        } else {
                            reject(status.error);
                        }
                    })
                } else {
                    fullfill([]);
                }

            })

        },
        getModuleIdFromProviderSessionId: function (sessionId) {
            return new Promise(function (fulfill, reject) {
                var getModuleIdOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/getModuleIdFromProviderSessionId?sessionId={0}".format(sessionId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        if (data) {
                            fulfill(JSON.parse(data));
                        } else {
                            reject();
                        }
                    }
                });
                getModuleIdOperation.submitRequest({
                    errorHandler: function () {
                        reject();
                    }
                });
            });
        },
        fireV2Event: function (eventName, data, sessionId, endEvent) {
            var me = this;
            this.getModuleIdFromProviderSessionId(sessionId).then(function (moduleId) {
                var dataToTrigger = Object.assign({}, data);
                dataToTrigger.liveSessionId = moduleId;
                if (endEvent) {
                    me.checkAndRemoveFromActiveSessionsCollection(dataToTrigger);
                } else {
                    me.checkAndPushIntoActiveSessionsCollection(dataToTrigger);
                }
                Skilltron.app.LiveSessionsHelper.fire(eventName, [dataToTrigger]);
            })

        },

        triggerJoinV2Session: function (sessionInfo) {
            if (Skilltron.model.User.isTeacher(this.userContext)) {
                this.fireV2Event("liveclass:moderateStart", {
                    liveSessionId: sessionInfo.sessionId,
                    isLiveV2: true
                }, sessionInfo.sessionId);
            } else {
                if (sessionInfo.entityType && sessionInfo.entityType === Skilltron.model.skill.SkillModule.LiveEntityType.ILT) {
                    var dataToTrigger = {
                        liveSessionId: sessionInfo.sessionId,
                        entityType: sessionInfo.entityType,
                        isCorporate: true,
                        sessionName: sessionInfo.sessionName,
                        isLiveV2: true
                    };
                    Skilltron.app.LiveSessionsHelper.fire("liveclass:started", [dataToTrigger]);
                    this.checkAndPushIntoActiveSessionsCollection(dataToTrigger);

                } else {
                    this.fireV2Event("liveclass:started", {
                        liveSessionId: sessionInfo.sessionId,
                        isLiveV2: true
                    }, sessionInfo.sessionId);
                }
            }
        },
        triggerEndV2Session: function (sessionInfo) {
            if (Skilltron.model.User.isTeacher(this.userContext)) {
                this.fireV2Event("liveclass:moderateEnd", {
                    liveSessionId: sessionInfo.sessionId,
                    isLiveV2: true
                }, sessionInfo.sessionId, true);
            } else {
                if (sessionInfo.entityType && sessionInfo.entityType === Skilltron.model.skill.SkillModule.LiveEntityType.ILT) {
                    var dataToTrigger = {
                        liveSessionId: sessionInfo.sessionId,
                        entityType: sessionInfo.entityType,
                        isCorporate: true,
                        sessionName: sessionInfo.sessionName,
                        isLiveV2: true
                    }
                    Skilltron.app.LiveSessionsHelper.fire("liveclass:ended", [dataToTrigger]);
                    this.checkAndRemoveFromActiveSessionsCollection(dataToTrigger);
                } else {
                    this.fireV2Event("liveclass:ended", {
                        liveSessionId: sessionInfo.sessionId,
                        isLiveV2: true
                    }, sessionInfo.sessionId, true);
                }
            }
        },
        handleSocketMessages: function (recdMsg) {
            var content = recdMsg.message;
            if (content.action) {
                switch (content.action) {
                    case Skilltron.model.SocketOperations.JOIN_SESSION_V2:
                        var session = content.message;
                        this.triggerJoinV2Session(session);
                        break;
                    case Skilltron.model.SocketOperations.END_SESSION_V2:
                        var session = content.message;
                        this.triggerEndV2Session(session);
                        break;
                }
            }
        }
    })
    return PubNubClassV2;
})();

module.exports = Skilltron.app.RTSProviders.PubNubJSV2;
