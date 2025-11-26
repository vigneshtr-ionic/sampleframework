const { default: withJourneyelementCard } = require("../../../components/hoc/journeyelementCard/withJourneyelementCard");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

const JourneyModuleCard = React.createClass({

    propTypes: {
        module: React.PropTypes.object,
        onClickModule: React.PropTypes.func,
        inStyle: React.PropTypes.object,
        isStandardJourney: React.PropTypes.bool,
        isViewAllScreen: React.PropTypes.bool,
        isLocked: React.PropTypes.bool,
        isDripJourney: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            module: {},
            onClickModule: Utils.emptyFn,
            inStyle: {},
            isStandardJourney: false,
            isViewAllScreen: false,
            isLocked: false,
            isDripJourney: false
        }
    },

    render: function () {

        var module = this.props.module, isStandardJourney = this.props.isStandardJourney;
        var moduleId=module.moduleId,moduleType=module.moduleType,moduleImageUrl=module.moduleImageUrl,moduleName=module.name;
        var isViewAllScreen=this.props.isViewAllScreen;
        var isModuleCompleted = module.isComplete;
        var isModuleInProgress = this.isInProgress(module);
        var journeyClrCls= isStandardJourney || this.props.isDripJourney ? "standard-journey-ctr {0}".format(this.props.isDripJourney ? "drip-journey-module-card" : "normalModuleTag") : "adaptive-journey-ctr";
        var journeyBgClr = isStandardJourney || this.props.isDripJourney ? "standard-journey-bg-clr normalModuleTag" : "adaptive-journey-bg-clr";
        var moduleTagCls = !this.props.isDripJourney ? "" :this.getTagClsByModuleType(moduleType);
        var isLocked = this.props.isLocked;
        var isILTAbsent = false;
        var isReopened = false;
        var isRetired = module.isRetired && this.props.user.isContentRetirementEnabled();
        var removedOn = module.removedOn;
        var remainingDaysText = Skilltron.model.skill.SkillModule.getRemainingDaysTextForRetirement(module)

        if (module.moduleState === Skilltron.model.skill.SkillModule.States.REOPENED ||  module.isReopened ) {
            isReopened = true;
        }
        var msg = "";
        if(!isModuleCompleted) {
            if(module.isOJT()){
                msg = S.getLocaleText("skillDetailedView.journey.viewOJT");
            }
            else if(isModuleInProgress) {
                if(module.isArtifact()) {
                    msg = S.getLocaleText("skillDetailedView.journey.continueLearning");
                } else if(module.isMOOCMOdule() && module.completionPercentage === 1) {
                    msg = S.getLocaleText("skillDetailedView.journey.awaitingStatusMsg")
                }else if(module.currUserCompletion > 0 || module.completionPercentage > 0) {
                    msg = S.getLocaleText("skillDetailedView.journey.continueLearning");
                } 
            }
            else if (module.eSignatureMapped && module.pendingWithESign && module.completionPercentage === 100){
                    msg = S.getLocaleText("skillDetailedView.journey.continueLearning"); 
            } else {
                msg = S.getLocaleText("skillDetailedView.journey.start")
            }
        }

        var moduleDurationInfo = "";
        // Not Reopened
        if(!isReopened) {
            if (!isModuleCompleted && !isLocked && ((isStandardJourney || this.props.isDripJourney) && (module.enrolledOn==undefined||module.enrolledOn==null))) {
                var moduleDuration = module.estimatedTime || 0;
                moduleDurationInfo = <div className={"module-duration-info"}>
                    { module.estimatedTime ? <div className="time-wrapper">
                        <AppIcon iconCls="icon-clock-journey" ctrCls="clock-icon"/>
                        <div className="time-text">{S.getLocaleText("skillDetailedView.journey.moduleDurationInfo")}{" - "}{Date.formatToHumanizedText(moduleDuration * 60)}</div>
                    </div> : ""}
                </div>;
            }
            // Drip Journey - Display Duration Time
            else if(!isModuleCompleted &&(this.props.isDripJourney&&(module.enrolledOn!=undefined||module.enrolledOn!=null))){
                var moduleDuration = module.estimatedTime || 0;
                var moduleDurationMsg = "";

                moduleDurationMsg = module.estimatedTime ? <div className="time-wrapper">
                                        <AppIcon iconCls="icon-clock-journey" ctrCls="clock-icon"/>
                                        <div className="time-text">{S.getLocaleText("skillDetailedView.journey.moduleDurationInfo")}{" - "}{Date.formatToHumanizedText(moduleDuration * 60)}</div>
                                    </div> : ""
                
                if(module.isClassRoomModule()) {
                    var cls = ""
                    if (module.batchMeta && module.batchMeta.isNominationBatch) {
                        moduleDurationMsg = S.getLocaleText("skillDetailedView.journey.nominatedLabel")
                    }
                    else if(module.batchMeta && !module.batchMeta.isNominationBatch && module.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && module.participantBatchStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT) {
                        var startDate = module.startedOn ?  moment(module.startedOn) :moment(module.batchStartDate).format("Do MMM'YY");
                        var endDate = moment(module.batchEndDate).format("Do MMM'YY");
                        isILTAbsent = true;
                        moduleDurationMsg = startDate && endDate ? S.getLocaleText("skillDetailedView.journey.absentDateLabel").format(startDate, endDate) : "";
                        cls = "text-center absent-tag";
                    }
                }
                moduleDurationInfo = <div className={"module-duration-info " + cls}>
                                        {moduleDurationMsg}
                                     </div>
            }
            else if(!isLocked && !isModuleCompleted && (!isStandardJourney || module.isAssigned)){
                if(module.isClassRoomModule()) {
                    if (module.batchMeta && module.batchMeta.isNominationBatch) {
                        moduleDurationInfo = <div className="module-duration-info">{S.getLocaleText("skillDetailedView.journey.nominatedLabel")}</div>;
                    }
                    else if(module.batchMeta && !module.batchMeta.isNominationBatch && module.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && module.participantBatchStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT) {
                        var startDate = module.startedOn ?  moment(module.startedOn) :moment(module.batchStartDate).format("Do MMM'YY");
                        var endDate = moment(module.batchEndDate).format("Do MMM'YY");
                        isILTAbsent = true;
                       moduleDurationInfo = startDate && endDate && <div className="module-duration-info text-center absent-tag">
                            {/* Absent info Text*/}
                            {S.getLocaleText("skillDetailedView.journey.absentDateLabel").format(startDate, endDate)}
                        </div>
                    }

                }
                else if(isStandardJourney || isModuleInProgress){
                    var [moduleDuration, isSessionLive] = this.getModuleDate(module);
                    moduleDurationInfo = moduleDuration ?
                        <div className={"module-duration-info in-progress"}>
                            <div className="time-wrapper">
                            {isSessionLive
                                ? <span className="in-progress-dot"></span>
                                : <AppIcon iconCls="calendar-icon-36" ctrCls="clock-icon"/>}
                                <div className="time-text">{moduleDuration}</div>
                            </div>
                        </div> : "";
                }
            }
            else if(!isLocked && isModuleCompleted && isViewAllScreen){
                var moduleDuration = "";
                if (module.isClassRoomModule()  || module.isLiveModule() || module.isMOOCMOdule() || module.isOJT()) {
                    moduleDuration = isStandardJourney ? S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(this.getModuleEndDate(module)) :
                        S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(module.completedOn).format("Do MMM'YY"));
                } else if (module.isSelfPaced()) {
                    if(isStandardJourney) {
                        moduleDuration = module.completedOn ? S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(module.completedOn).format("Do MMM'YY")) : S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(module.dueDate).format("Do MMM'YY"));
                }
                    else {
                        moduleDuration = S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(module.completedOn).format("Do MMM'YY"))
                    }
                }
                else if(module.isArtifact()){
                    moduleDuration = S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(module.completedOn).format("Do MMM'YY"));
                }
                moduleDurationInfo = moduleDuration ? <div className={"module-duration-info"}>
                    <div className="time-wrapper">
                        <AppIcon iconCls="calendar-icon-36" ctrCls="clock-icon"/>
                        <div className="time-text">{moduleDuration}</div>
                    </div>
                    <div className={"completion-bar"}></div>
                </div> : "";
            }
        }
        //Module Card
        return (<div key={moduleId+"-"+moduleType+"-"+module.skillName}
                     className={"corp-new-journey-item {0} {1} {2} {3}".format(journeyClrCls, isReopened ? "reopened" : !isLocked ? isModuleCompleted ? "completed" : isILTAbsent ? "absent" : "not-started" : "locked", this.props.isViewAllScreen ? "card-mini-view" : "", isRetired && moment(removedOn).isBefore(moment())? 'retired' : "")}
                     onClick={(!isLocked && !isReopened) ? this.props.onClickModule : Utils.emptyFn}
                     style={this.props.inStyle}>
            {moduleImageUrl ? <div className={"module-img-ctr {0}".format((isModuleCompleted && this.props.isViewAllScreen) || isLocked || isReopened? "completed" : "")}
                                   style={{"background-image": "url({0})".format(moduleImageUrl)}}></div> : ""}
            <div className={"module-details {0}".format(journeyBgClr)}>
                {!isReopened ? <div className="item-top-section">
                        <div className={"module-type-ctr {0} {1}".format(journeyBgClr,moduleTagCls)} >
                        {!this.props.isDripJourney ? <AppIcon ctrCls="module-type-icon" iconCls={this.getIconByModuleType(moduleType)}/> : ""}
                        <div className={"desc"}>
                            {this.props.getDetailByModuleType(moduleType)}
                        </div>
                    </div>
                    {
                        !isStandardJourney ?
                        <div className={"skill-name-ctr {0}".format(journeyBgClr)} >
                            {!this.props.isDripJourney ? <AppIcon ctrCls="module-type-icon" iconCls={"corp-skills-icon"}/> : ""}
                            <div className={"desc"}>
                                {module.skillName}
                            </div>
                        </div> : ""
                    }
                    </div> : ""}
                <div className="module-name-ctr" title={moduleName}>
                    {moduleName}
                </div>
                {moduleDurationInfo}
                {isReopened ? 
                <div className="module-locked-ctr">
                    <div className="module-locked">
                        <div className="module-locked-text">{S.getLocaleText("skillDetailedView.journey.reopenedLabel")}</div>
                    </div>
                </div> : isLocked ? 
                <div className="module-locked-ctr">
                    <div className="module-locked">
                        <AppIcon iconCls="icon-locked-journey" ctrCls="clock-icon"/>
                        <div className="module-locked-text">{S.getLocaleText("skillDetailedView.journey.lockedLabel")}</div>
                    </div>
                </div> : ""}
            </div>
            {/* Start Button */}
            {isReopened || isLocked ? "" : !isModuleCompleted && !isILTAbsent?
                <div className={"module-action-ctr"}
                     onClick={(!isLocked && !isReopened) ? this.props.onClickModule : Utils.emptyFn}>
                    <div className={"module-action-msg {0}".format(module.isMOOCMOdule() && module.completionPercentage === 1 ? "mooc-msg" : "")}> {msg} </div>
                    {(isModuleInProgress || (module.eSignatureMapped && module.pendingWithESign)) && (module.isArtifact() || module.currUserCompletion > 0 || module.completionPercentage > 0) ? <div className={"progress-bars"}>
                        <div className={"fill-color"} style={{width: !module.isArtifact() ? module.isMOOCMOdule() && (module.currUserCompletion === 1 || module.completionPercentage === 1) ? "0%" : (module.currUserCompletion || module.completionPercentage)+"%" : "50%"}}></div>
                    </div> : ""}
                </div> : isViewAllScreen ? "" :
                <div className={"module-completion-ctr {0}".format(this.props.isViewAllScreen ? "completed-view-all" : "")}>
                    <div className={"completion-hours"}>
                        <div className={"learning-hours-label"}>
                            { isStandardJourney || this.props.isDripJourney ?  "" : "{0} :".format(S.getLocaleText("skillDetailedView.journey.learningHours"))}
                        </div>
                        <div className={"learning-hours-value"}>
                            { isStandardJourney  || this.props.isDripJourney ? "" : Skilltron.app.DateHelper.getFormatedToHrsMinsString(module.learningHours*60)}
                        </div>
                    </div>
                    {!this.props.isViewAllScreen ?
                    <div className={"completion-details"}>
                        {!isStandardJourney || this.getModuleStartDate(module) ?
                            <div className={"start-detail"}>
                                <div className={"start-label"}>
                                    {S.getLocaleText("skillDetailedView.journey.startedOn")}
                                </div>
                                <div className={"start-date"}>
                                    {isStandardJourney ? this.getModuleStartDate(module) : moment(module.enrolledOn).format("DD-MMM-YYYY") }
                                </div>
                            </div>
                            : ""
                        }
                        <div className={"end-detail"}>
                            <div className={"end-lbl"}>
                                {S.getLocaleText("skillDetailedView.journey.completedOn")}
                            </div>
                            <div className={"end-date"}>
                            {isStandardJourney ? this.getModuleEndDate(module) : moment(module.completedOn).format("DD-MMM-YYYY") }
                            </div>
                        </div>
                    </div> : ""}
                    <div className={"completion-bar"}>

                        </div>
                    </div>}
            {
                isRetired ?
                 moment(removedOn).isBefore(moment()) ?
                        <div className="opaque-overlay">
                            <AppIcon iconCls={'stop-sign-icon'} isNewIcon={true} />
                            {S.getLocaleText("common.retired")}
                        </div>
                        :
                        <div className="retiringOn-date">
                            <AppIcon isNewIcon={true} iconCls={"hour-glass-icon"} ctrCls={"retired-icon"} />
                            <span>{remainingDaysText}</span>
                        </div>
                    : null
            }
        </div>);
    },

    getTagClsByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if(item.moduleType === type) {
                typeName = item.tagCls
            }
        });
        return typeName;
    },

    getModuleStartDate: function(item) {
        if (item.isClassRoomModule() || item.isLiveModule() || item.isMOOCMOdule() || item.isSelfPaced() || item.isArtifact() || item.isOJT()) {
            return item.startedOn ? moment(item.startedOn).format("Do MMM'YY") 
                    : item.enrolledOn ? moment(item.enrolledOn).format("Do MMM'YY") : "-";
        }
        return "";
    },

    getModuleEndDate: function(item) {
        if (item.isClassRoomModule() || item.isLiveModule() || item.isMOOCMOdule()) {
            return item.completedOn ? moment(item.completedOn).format("Do MMM'YY") : item.dueDate ? moment(item.dueDate).format("Do MMM'YY") : "-";
        } else if (item.isSelfPaced()) {
            return  item.completedOn ? moment(item.completedOn).format("Do MMM'YY") : item.dueDate ? moment(item.dueDate).format("Do MMM'YY") : "-";
        }
        else if(item.isArtifact() || item.isOJT()){
            return item.completedOn ? moment(item.completedOn).format("Do MMM'YY") :"";
        }
        return "";
    },

    isInProgress: function (item) {
        return (!this.props.isStandardJourney && item.isArtifact()) || (item.completionPercentage > 0 && item.completionPercentage !== 100);
    },
    getIconByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if(item.moduleType === type) {
                typeName = item.corpModuleTypeIcon
            }
        });
        return typeName;
    },
    // getDetailByModuleType: function (type) {
    //     var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
    //     var typeName = "";
    //     types.forEach(function (item) {
    //         if(item.moduleType === type) {
    //             typeName = item.typeName
    //         }
    //     });
    //     return typeName;
    // },
    getTagClsByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if(item.moduleType === type) {
                typeName = item.tagCls
            }
        });
        return typeName;
    },
    getModuleDate: function (item) {
        var scheduledDate = "", isSessionLive = false;
        var isCompleted = item.isComplete;
        if (item.isClassRoomModule()) {
            if (item.batchMeta && !item.batchMeta.isNominationBatch) {
                if (item.batchStatus != Skilltron.model.skill.SkillModule.States.COMPLETED) {
                    scheduledDate = S.getLocaleText("skillDetailedView.journey.scheduledForLabel").format(item.startedOn ? item.startedOn.format("Do MMM") : item.enrolledOn.format("Do MMM"), item.completedOn.format("Do MMM'YY"));
                } else {
                    if (item.participantBatchStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT) {
                        scheduledDate = S.getLocaleText("skillDetailedView.journey.absentDateLabel").format(item.startedOn ? item.startedOn.format("Do MMM") : item.enrolledOn.format("Do MMM"), item.completedOn.format("Do MMM'YY"));
                    } else {
                        scheduledDate = S.getLocaleText("skillDetailedView.journey.attendedOnLabel").format(item.startedOn ? item.startedOn.format("Do MMM") : item.enrolledOn.format("Do MMM"), item.completedOn.format("Do MMM'YY"));
                    }
                }
            } else if (item.batchMeta && item.batchMeta.isNominationBatch) {
                scheduledDate = S.getLocaleText("skillDetailedView.journey.nominatedLabel")
            } else {
                scheduledDate = "";
            }
        } else if (item.isSelfPaced()) {
            if ((this.props.isStandardJourney && (item.dueDate || item.completedOn))) {
                if (!isCompleted) {
                    scheduledDate = this.props.isStandardJourney ? S.getLocaleText("skillDetailedView.journey.dueOnLabel").format(moment(item.dueDate).format("Do MMM'YY")) : moment(item.dueDate).format("Do MMM'YY");
                } else {
                    var completedOnLabel = item.completedOn ? S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(item.completedOn.format("Do MMM'YY")) : S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(item.dueDate.format("Do MMM'YY"));
                    scheduledDate = completedOnLabel;
                }
            }

        } else if (item.isLiveModule()) {
            var scheduledDateForLive = this.props.isStandardJourney ? moment(new Date(item.moduleMeta.scheduledDate)) : moment(item.dueDate);

            if(item.isDraft()){
                if (item.isLiveV2() && Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(item.moduleId)) {
                    scheduledDate = S.getLocaleText("skillDetailedView.journey.sessionInProgress");
                    isSessionLive = true;
                }
                else{
                    scheduledDate = S.getLocaleText("skillDetailedView.journey.scheduledForDateLabel").format(scheduledDateForLive.format("Do MMM'YY"));
                }
            }
            else if(item.isLiveV2() && Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(item.moduleId)){
                scheduledDate = S.getLocaleText("skillDetailedView.journey.sessionInProgress");
                isSessionLive = true;
            }
            else if(!item.isLiveV2() && item.isSessionWithInScheduledDuration()){
                scheduledDate = S.getLocaleText("skillDetailedView.journey.sessionInProgress");
                isSessionLive = true;
            }
            else if(!item.isMSTeams() && item.moduleMeta?.recordSession){
                scheduledDate = S.getLocaleText("skillDetailedView.journey.viewRecordingsLabel");
            }
        }
        else if(item.isArtifact()){
            if(item.isComplete) {
                scheduledDate = S.getLocaleText("skillDetailedView.journey.completedOnLabel").format(moment(item.completedOn).format("Do MMM'YY"));
            }
        }
        return [scheduledDate, isSessionLive];
    },
});

SkilltronUI.view.corporate.developmentjourney.JourneyModuleCard = withJourneyelementCard(JourneyModuleCard);