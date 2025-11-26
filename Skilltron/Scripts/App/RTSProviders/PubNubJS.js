Utils.namespace("Skilltron.app.RTSProviders");

Skilltron.app.RTSProviders.PubNubJS = (function(parentClass) {
    var PubNubClass = function(config) {
        this.messageEventHandlers = [];
        parentClass.call(this,config);
        this.tr_messagepool = {};
        this.activeSessions = [];
        //Dev
        /*this.apiSocketServerInstance = new PubNub({
            subscribeKey: "sub-c-f257ef98-5836-11e8-aac2-e2d70733f5dd",
            publishKey: "pub-c-ddbad8a9-33ab-4774-99b2-4d2bc0e1602c",
            logVerbosity: false,
            uuid: new Date().valueOf(),
            ssl: true,
            presenceTimeout: 60,
            origin: "ssp.pubnub.com"
        });*/

        //Prod
        this.apiSocketServerInstance = new PubNub({
            subscribeKey: "sub-c-3d55deb2-159b-11e8-91c1-eac6831c625c",//"sub-c-3d55deb2-159b-11e8-91c1-eac6831c625c",
            publishKey: "pub-c-98143442-a96e-48c3-93ff-9ac18e8d2f53",//"pub-c-98143442-a96e-48c3-93ff-9ac18e8d2f53",
            logVerbosity: false,
            uuid: new Date().valueOf(),
            ssl: true,
            presenceTimeout: 300,
            heartbeatInterval:0/*,
				origin: "ssp.pubnub.com"*/
        });
        window.onbeforeunload = Utils.bindFunction(this.disconnect, this);
    };

    Utils.extendClass(parentClass, PubNubClass);

    Utils.extend(PubNubClass.prototype, {
        init: function() {
            var me = this;
            this.apiSocketServerInstance.addListener({
                status: function(statusEvent) {
                    console.log("Status message received ", statusEvent);
                    if (statusEvent.category == "PNReconnectedCategory" || statusEvent.category == "PNNetworkUpCategory") {
                        me.subscribetoV1Channel();
                        me.subscribeToV2Channel();
                    }
                },
                message: function(message) {
                    // console.log("message received", message);
                    if (message.publisher != me.apiSocketServerInstance.getUUID()) {
                        var outPutMessage = {
                            message: message.message,
                            source: message.publisher
                        }
                        me.checkandParseMessage(outPutMessage);
                    }
                },
                presence: function(presenceEvent) {
                    console.log("presence event", presenceEvent);
                    if (presenceEvent.action == "leave") {
                        Skilltron.app.LiveSessionsHelper.fire("liveclass:userLoggedOut", {
                            socketId: presenceEvent.uuid,
                            userName: presenceEvent.uuid.replace(me.dbPointer, '')
                        });
                    }
                }
            });
            this.subscribetoV1Channel();
            this.subscribeToV2Channel();
        },
        disconnect:function () {
            this.unsubscribeToV1Channel();
            this.unsubscribeToV2Channel();
            this.apiSocketServerInstance.unsubscribeAll();
            this.apiSocketServerInstance.stop();
        },
        checkAndPushIntoActiveSessionsCollection: function (sessionInfo) {
            var existingSession = this.activeSessions.find(function (session) {
                return session.liveSessionId === sessionInfo.liveSessionId;
            });
            if (!existingSession) {
                this.activeSessions.push(sessionInfo);
            }
        },
        checkAndRemoveFromActiveSessionsCollection: function (sessionInfo) {
            var existingSession = this.activeSessions.findAndRemove(function (session) {
                return session.liveSessionId === sessionInfo.liveSessionId;
            });
            if (existingSession) {
                console.log("Session with liveSessionId: {0}, has no longer active.".format(sessionInfo.liveSessionId));
            }
        },
        checkandParseMessage: function(recdMsg) { ;
            var message = recdMsg.message;
            if (message.mi) {
                var messageId = message.mi;
                var messageIndex = parseInt(message.idx.split("/")[0]);
                var totalMessages = parseInt(message.idx.split("/")[1]);
                var currentMessage = {};
                if (this.tr_messagepool.hasOwnProperty(messageId)) {
                    currentMessage = this.tr_messagepool[messageId];
                }
                currentMessage[messageIndex] = message.data;
                this.tr_messagepool[messageId] = currentMessage;
                var keysCount = Object.keys(currentMessage).length;
                if (totalMessages == keysCount) {
                    var messagetobeParsed = "";
                    for (var m = 1; m <= totalMessages; m++) {
                        messagetobeParsed += currentMessage[m];
                    }
                    delete this.tr_messagepool[messageId];
                    var actualMessage = JSON.parse(messagetobeParsed);
                    this.parseMessage({ message: actualMessage, source: recdMsg.source });
                }

            } else {
                this.parseMessage(recdMsg);
            }
        },
        parseMessage:function (recdMsg) {
            this.messageEventHandlers.forEach(function(handler){
                handler && handler.call(this, recdMsg);
            })
        }

    });
    return PubNubClass;
})(Skilltron.app.RTSProviders.PubNubJSV1);

module.exports = Skilltron.app.RTSProviders.PubNubJS;