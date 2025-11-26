/**
 * Created by ragu on 20-06-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
SkilltronUI.view.admin.LiveClassDetail = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        sessionId: React.PropTypes.number.isRequired,
        selectedParticipant: React.PropTypes.string,
        liveSessionHeading: React.PropTypes.string,
        onBack: React.PropTypes.func,
        emptyMessage: React.PropTypes.string
    },

    getDefaultProps: function() {
        return {
            selectedParticipant: "",
            sessionId: 0,
            liveSessionHeading: "",
            onBack: Utils.emptyFn,
            emptyMessage: ""
        };
    },

    getInitialState: function() {
        return {
            nerdViews: [],
            participants: [],
            currentSortColumn: 'displayName',
            currentFilter: 3, // 1 - Receiving Stream 0 - Connecting 2 - Not Receiving 3- Participants
            expandTeacher: true,
            sortOrder: true,
            viewState: (this.props.selectedParticipant !== "") ? 2 : 1 // 1 - All Participants 2 - Particular Participant
        }
    },

    realtimeParticipantsList: [],
    refreshTimer: 0,
    initialTimer: 0,

    componentDidMount: function() {
        this.realtimeParticipantsList = [];
        if (this.props.sessionId !== 0) {
            Skilltron.app.LiveSessionsHelper.fetchPartipantInformation(this.props.sessionId, true);
            Skilltron.app.LiveSessionsHelper.bind('liveclass:participantInformationReceived', this.receiveLiveSessionParticipantDetail);
            Skilltron.app.LiveSessionsHelper.bind('liveclass:userLoggedOut', this.removeParticipant);
           this.refreshTimer = setInterval(this.updateUI, 10000);
            this.initialTimer = setTimeout(this.updateUI, 2000); // This is one time call for initial load for small number of participants
        }

        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        });
    },

    updateUI: function(fromSocketCall) {
        if (this.realtimeParticipantsList.length > 19 || !fromSocketCall) {
            var realtimeParticipantsListCopy = this.realtimeParticipantsList.slice();
            this.realtimeParticipantsList = [];
            var toBeUpdatedParticipants = this.state.participants.slice();
            var stateUpdated = false;
            realtimeParticipantsListCopy.forEach(function(participant, index) {
                var isExists = false;
                toBeUpdatedParticipants.forEach(function(stateParticipant, index) {
                    if (participant.socketId == stateParticipant.socketId) {
                        if (JSON.stringify(stateParticipant) !== JSON.stringify(participant)) {
                            toBeUpdatedParticipants[index] = participant;
                            if (!stateUpdated) {
                                stateUpdated = true;
                            }
                        }
                        isExists = true;
                    }
                }, this);
                if (!isExists) {
                    toBeUpdatedParticipants.push(participant);
                    if (!stateUpdated) {
                        stateUpdated = true;
                    }
                }
            }, this);

            if (stateUpdated) {
                toBeUpdatedParticipants = this.sortArray(toBeUpdatedParticipants, this.state.currentSortColumn);
                this.setState({
                    participants: toBeUpdatedParticipants,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }

        }
    },

    componentWillUnmount: function() {
        Skilltron.app.LiveSessionsHelper.unbind('liveclass:participantInformationReceived', this.receiveLiveSessionParticipantDetail);
        Skilltron.app.LiveSessionsHelper.unbind('liveclass:userLoggedOut', this.removeParticipant);

        if (this.refreshTimer) {
            clearTimeout(this.refreshTimer);
        }

        if (this.initialTimer) {
            clearTimeout(this.initialTimer);
        }
    },

    updateParticipantDetail: function() {
        this.setState({
            participants:[], // this will clear out any logged out participants and render only new live participants
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        Skilltron.app.LiveSessionsHelper.fetchPartipantInformation(this.props.sessionId, true);
        if (this.initialTimer) {
            clearTimeout(this.initialTimer);
        }
        this.initialTimer = setTimeout(this.updateUI, 2000); // This is one time call for initial load for small number of participants
    },

    receiveLiveSessionParticipantDetail: function(participant) {
        this.checkParticipantAvailabilityAndPush(participant);
    },

    removeParticipant: function(participantToBeRemoved) {
        this.removeLoggedOutParticipant(participantToBeRemoved.socketId);
    },

    showFetchingMessage: function() {
        var message = S.getLocaleText("admin.liveClassDashboard.fetchingMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls="light-background "
            iconCls={"icon-whiteboard"}
            displayMsg={message} />;
    },

    showEmptyData: function() {
        var message = this.props.emptyMessage || S.getLocaleText("admin.liveClassDashboard.emptyMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls="light-background "
            iconCls={"icon-whiteboard"}
            displayAddBtn={true}
            btnIconCls="icon-back"
            btnLabel={"common.goBack"}
            onAdd={this.stopReceiving}
            displayMsg={message} />;
    },

    showData: function() {
        var participantsRows = [];
        var teacherRow = "";
        var arrowCls = "arrow-up";
        var participantNames = [];
        var filterRow = "";
        var filters = {
            participants: 0,
            receiving: 0,
            connecting: 0,
            notreceiving: 0
        };

        if (this.state.viewState === 2) {
            var participant = this.state.participants.find(function(participant) {
                return participant.userName === this.props.selectedParticipant && (participant.userType !== 1 && participant.userType !== 9 && participant.userType !== 6);
            }, this);
            var teacher = this.state.participants.find(function(participant) {
                return (participant.userType === 1 || participant.userType === 9 || participant.userType === 6);
            }, this);
            if (typeof teacher !== "undefined") {
                teacherRow = this.renderTeacherRow(teacher);
            }
            if (typeof participant !== "undefined") {
                participantsRows.push(this.renderStudentRow(participant, 0));
            }
        }
        else {
            var stateParticipants = this.state.participants.slice();
            stateParticipants.forEach(function(participant) {
                if (participant.userType !== 1 && participant.userType !== 9 && participant.userType !== 6) {
                    if (participant.streamState === 0) {
                        filters.connecting += 1;
                    }
                    else if (participant.streamState === 1) {
                        filters.receiving += 1;
                    }
                    else {
                        filters.notreceiving += 1;
                    }

                    participantNames.push({
                        label: participant.displayName,
                        value: participant.userName
                    });
                }
            });


            filters.participants = filters.connecting + filters.receiving + filters.notreceiving;
            stateParticipants.forEach(function(participant, index) {
                arrowCls = (this.state.expandTeacher) ? "arrow-up" : "arrow-down";
                if (participant.userType === 1 || participant.userType === 9 || participant.userType === 6) {
                    teacherRow = this.renderTeacherRow(participant);
                }
                else {
                    if (this.state.currentFilter === 3)
                        participantsRows.push(this.renderStudentRow(participant, index));
                    else {
                        if (this.state.currentFilter === participant.streamState) {
                            participantsRows.push(this.renderStudentRow(participant, index));
                        }
                    }
                }
            }, this);
            filterRow = <SkilltronUI.view.admin.LiveClassFilters filter={this.state.currentFilter}
                onFilterChange={this.changeFilter}
                filterCounts={filters}
                onRefreshClick={this.updateParticipantDetail} />;
        }


        return (<div key={this.state.currentSortColumn} className="session-detail-container">
            <div className="col-xs-12 text-center live-session-heading">
                <AppButton buttonLabel=""
                    buttonCls={"input-item"}
                    buttonIconCls="icon-back"
                    clickHandler={this.stopReceiving} />
                <span
                    className="col-lg-offset-4 col-xs-offset-2 form-heading">{this.props.liveSessionHeading}</span>
            </div>
            <div className="col-xs-12 session-detail">
                <div className="col-xs-11 open-close-line"></div>
                <AppButton buttonLabel=""
                    buttonCls={"input-item open-close " + arrowCls}
                    buttonIconCls="icon-dropdown"
                    clickHandler={this.expandTeacher} />
                {teacherRow}
                {filterRow}

                <ul className="detail-table-container col-lg-12">
                    <li className="table-heading">
                        <div onClick={this.sort} data-sortby="userName"
                            className="user-name">{S.getLocaleText("admin.liveClassDashboard.classDetail.userNameColumnHeading")}</div>
                        <div onClick={this.sort} data-sortby="displayName"
                            className="display-name">{S.getLocaleText("admin.liveClassDashboard.classDetail.displayNameColumnHeading")}</div>
                        <div onClick={this.sort} data-sortby="userAgent"
                            className="browser-device">{S.getLocaleText("admin.liveClassDashboard.classDetail.browserDeviceColumnHeading")}</div>
                        <div onClick={this.sort} data-sortby="pageNo"
                            className="page-no">{S.getLocaleText("admin.liveClassDashboard.classDetail.pageNoColumnHeading")}</div>
                        <div onClick={this.sort} data-sortby="capability"
                            className="capability">{S.getLocaleText("admin.liveClassDashboard.classDetail.capabilityColumnHeading")}</div>
                        <div onClick={this.sort} data-sortby="streamStateText"
                            className="stream-state-text">{S.getLocaleText("admin.liveClassDashboard.classDetail.streamStateColumnHeading")}
                        </div>
                    </li>
                    <div className="col-xs-12 table-content">
                        {participantsRows}
                    </div>
                </ul>
            </div>
        </div>
        );
    },

    expandTeacher: function() {
        this.setState({
            expandTeacher: !this.state.expandTeacher
        });
    },

    renderTeacherRow: function(participant) {
        var open = (this.state.expandTeacher) ? "" : "hide";
        var recordingState = S.getLocaleText("common.offState");
        var recordStateCls = "";
        if (participant.recordingState === 0) {
            recordingState = S.getLocaleText("common.offState");
            recordStateCls = "notreceiving";
        }
        else if (participant.recordingState === 1) {
            recordingState = S.getLocaleText("common.onState");
            recordStateCls = "receiving";
        }
        else if (participant.recordingState === 2) {
            recordingState = S.getLocaleText("common.pausedState");
            recordStateCls = "connecting";
        }

        return (<div className={"teacher-row-container col-xs-12 " + open}>
            <div className="col-xs-4 teacher-column">
                <div className="col-xs-12">
                    <b>{S.getLocaleText("admin.liveClassDashboard.classDetail.publisherNameHeading")}</b> {participant.displayName}
                </div>
                <div
                    className="col-xs-12 teacher-useragent">{this.displayBrowserName(participant.userAgent)}</div>
            </div>
            <div className="col-xs-4 teacher-column">
                <div className="col-xs-12">
                    <b>{S.getLocaleText("admin.liveClassDashboard.classDetail.avStatusHeading")}</b> {participant.streamStateText}
                </div>
                <div className="col-xs-12">
                    <b>{S.getLocaleText("admin.liveClassDashboard.classDetail.pageNoHeading")}</b> {participant.pageNo}
                </div>
            </div>
            <div className="col-xs-4 teacher-column">
                <div className="col-xs-12 ">
                    <b>{S.getLocaleText("admin.liveClassDashboard.classDetail.recordingStatusHeading")}</b><span
                        className={recordStateCls}> {recordingState}</span></div>
            </div>
        </div>);
    },

    isMobileApp:function(userAgent){
        return userAgent && ((userAgent.toLowerCase().indexOf("disprz_app_ios") != -1) || (userAgent.toLowerCase().indexOf("disprz_app_android") != -1));
    },
    getOSName:function(userAgent){
      if(userAgent.toLowerCase().indexOf("disprz_app_ios") != -1) {
          return "ios";
      }
      else if(userAgent.toLowerCase().indexOf("disprz_app_android") != -1){
          return "android";
      }
    },
    displayBrowserName: function(userAgent) {
        if(this.isMobileApp(userAgent)){
            return (<div className="browser-device">
                <AppIcon iconCls={"icon-disprz"} ctrCls="row-icons" />
                <AppIcon iconCls={"icon-" +  this.getOSName(userAgent)} ctrCls="row-icons os" />
                <div className="row-icons version ">{userBrowserVersion}</div>
                <div className="row-icons version ">{userAgent.match(/version (\d+)/)[1]}</div>
            </div>);
        }
        var userAgentDetect = livedetect.parse(userAgent);

        var browserStringArray = userAgentDetect.browser.name.split(" ");
        var userBrowserName = browserStringArray[0];
        var userBrowserVersion = userAgentDetect.browser.version;
        userBrowserVersion = (userBrowserVersion != "") ? parseInt(userBrowserVersion) : "-";
        userBrowserName = (userAgentDetect.browser.name.toLowerCase().indexOf('safari') >= 0) ? "safari" : userBrowserName;
        return (<div className="browser-device">
            <AppIcon iconCls={"icon-" + userAgentDetect.device.type.toLowerCase()} ctrCls="row-icons" />
            <AppIcon iconCls={"icon-" + userAgentDetect.os.name.split(" ")[0].toLowerCase()} ctrCls="row-icons os" />
            <AppIcon iconCls={"icon-" + userBrowserName.toLowerCase()}
                ctrCls={"row-icons browser " + userBrowserName.toLowerCase()} />
            <div className="row-icons version ">{userBrowserVersion}</div>
        </div>);
    },

    renderStudentRow: function(participant, index) {

        var expand = "hide";
        var nerdText = "arrow-down";

        var nerdViews = this.state.nerdViews;
        if (nerdViews.indexOf(participant.socketId) >= 0) {
            expand = "";
            nerdText = "arrow-up";
        }

        var capablityCls = "";
        var receiveState = (participant.hasOwnProperty("streamStateText") && participant.streamStateText.toLowerCase() === "receiving") ? "receiving" : "not-receiving";

        var lastUpdate = '-';
        if (typeof participant.avStats.lastUpdated !== 'undefined' && participant.avStats.lastUpdated !== "") {
            lastUpdate = new Date(participant.avStats.lastUpdated);
            lastUpdate = this.formatLastUpdate(lastUpdate);
        }

        if (participant.capability.toLowerCase() === "low bitrate video") {
            capablityCls = "connecting";
        }
        if (participant.capability.toLowerCase() === "only audio") {
            capablityCls = "notreceiving";
        }

        var videoStreamCls = this.getVideoStateCls(participant.avStats.videoBitRate, participant.avStats.videoPacketLossRatio);
        var audioStreamCls = this.getAudioStateCls(participant.avStats.audioBitRate, participant.avStats.audioPacketLossRatio);


        return (<ul className="table-row-container" key={index}>
            <li className="table-row" onClick={this.expandRow} data-socketId={participant.socketId}>
                <div className="user-name break-long-text">{participant.userName}</div>
                <div className="display-name break-long-text">{participant.displayName}</div>
                {this.displayBrowserName(participant.userAgent)}
                <div className="page-no">{participant.pageNo}</div>
                <div className={"capability " + capablityCls}>{participant.capability}</div>
                <div className=" stream-state-text">
                    <div className={"small-icons " + receiveState} />
                    <div className={participant.streamStateText.toLowerCase() + "streamStateInfo"}>
                        {participant.streamStateText}
                    </div>
                </div>
                <div className="display-name break-long-text" > <AppButton
                    buttonLabel="Logout"
                    clickHandler={this.forceLogout}
                    buttonIconCls="icon-search-modules"
                    buttonData={participant.socketId}
                    buttonCls="action" /></div>
                <div className={"expand-nerd " + nerdText}>
                    <AppIcon iconCls="icon-dropdown" ctrCls="" />
                </div>

            </li>
            <ul className={"inner-table " + expand}>
                <li className="">
                    <div className={"video-stream " + videoStreamCls}>
                        {S.getLocaleText("admin.liveClassDashboard.classDetail.videoBitRate").format(this.convertToKbps(participant.avStats.videoBitRate))}
                        ({this.formatDecimal(participant.avStats.videoPacketLossRatio * 100)}% loss)
                        <AppIcon iconCls="icon-join" ctrCls="bit-rate-trend" />
                    </div>
                    <div className={"audio-stream " + audioStreamCls}>
                        {S.getLocaleText("admin.liveClassDashboard.classDetail.audioBitRate").format(this.convertToKbps(participant.avStats.audioBitRate))}
                        ({this.formatDecimal(participant.avStats.audioPacketLossRatio * 100)}% loss)
                        <AppIcon iconCls="icon-join" ctrCls="bit-rate-trend" />
                    </div>
                    <div>{S.getLocaleText("admin.liveClassDashboard.classDetail.lastUpdatedHeading").format(lastUpdate)}</div>
                </li>
            </ul>
        </ul>);
    },

    forceLogout: function(event, data) {
        event.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                onSubmit= {
                    function() {
                        Skilltron.app.LiveSessionsHelper.forceLogout(data);
                        Skilltron.app.AppHelper.hideUserAlert();
                    }
                }
                onCancel={function() {
                    Skilltron.app.AppHelper.hideUserAlert();
                }}
                messageText={"Are you sure you want logout this participant?"} />
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    changeFilter: function(currentFilter) {
        this.setState({
            currentFilter: parseInt(currentFilter)
        });
    },

    expandRow: function(event) {
        var socketId = event.currentTarget.getAttribute('data-socketId');
        var nerdViews = this.state.nerdViews;
        if (nerdViews.indexOf(socketId) >= 0) {
            //DashboardCommunicator.toggleNerdMode(socketId, false);
            nerdViews.splice(nerdViews.indexOf(socketId), 1);
        }
        else {
            //DashboardCommunicator.toggleNerdMode(socketId, true);
            nerdViews.push(socketId);
        }
        this.setState({
            nerdViews: nerdViews
        });
    },

    stopReceiving: function() {
        Skilltron.app.LiveSessionsHelper.fetchPartipantInformation(this.props.sessionId, false);
        this.props.onBack();
    },

    convertToKbps: function(bitRate) {
        return this.formatDecimal(bitRate / 1000);
    },

    getVideoStateCls: function(videoBitRate, videoPacketLossRatio) {
        var videoStreamCls = "notreceiving";
        if (videoBitRate > 200000 && videoPacketLossRatio <= 0.03) {
            videoStreamCls = "receiving";
        }
        else if (videoBitRate < 100000 && videoPacketLossRatio > 0.1) {
            videoStreamCls = "notreceiving";
        }
        else {
            videoStreamCls = "connecting";
        }
        return videoStreamCls;
    },

    getAudioStateCls: function(audioBitRate, audioPacketLossRatio) {
        var audioStreamCls = "notreceiving";
        if (audioBitRate > 4500 && audioPacketLossRatio <= 0.03) {
            audioStreamCls = "receiving";
        }
        else if (audioBitRate < 25000 && this.convertToKbps(audioBitRate) > 0.1) {
            audioStreamCls = "notreceiving";
        }
        else {
            audioStreamCls = "connecting";
        }
        return audioStreamCls;
    },

    formatDecimal: function(decimalValue) {
        return decimalValue.toFixed(0);
    },

    formatLastUpdate: function(inputDate) {
        var sAMPM = "AM";
        var hours = inputDate.getHours();
        var minutes = inputDate.getMinutes();
        minutes = (minutes < 10) ? "0" + minutes : minutes;
        if (hours >= 12) {
            sAMPM = "PM";
            hours = hours - 12;
        }
        if (hours == 0) {
            hours = 12;
        }

        return hours + ":" + minutes + " " + sAMPM;
    },

    checkParticipantAvailabilityAndPush: function(receivedParticipant) {
        this.realtimeParticipantsList.push(receivedParticipant);
        this.updateUI(true);
    },

    sortArray: function(array, key, sortOrder) {
        return array.sort(function(a, b) {
            var x = a[key];
            var y = b[key];
            if (sortOrder)
                return ((x < y) ? -1 : ((x > y) ? 1 : 0));
            else
                return ((x > y) ? -1 : ((x < y) ? 1 : 0));
        });
    },

    removeLoggedOutParticipant: function(socketId) {
        var participantsArray = this.state.participants;
        participantsArray.forEach(function(participant, index) {
            if (participant.socketId == socketId) {
                participantsArray.splice(index, 1);
                // if(participant.userType == SkilltronUI.view.admin.LiveClassesDashboardView.userType.INSTRUCTOR){ //when teacher ends the session no need to receive the informations.
                //     this.stopReceiving();
                // }
            }
        }, this);
        this.setState({
            participants: participantsArray,
            loadingState: participantsArray.length == 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    sortList: function(sortColumn) {
        var participants = this.state.participants;
        var sortOrder = (this.state.sortOrder) ? false : true;
        participants = this.sortArray(participants, sortColumn, sortOrder);
        this.setState({
            participants: participants,
            currentSortColumn: sortColumn,
            sortOrder: sortOrder
        });
    }

});