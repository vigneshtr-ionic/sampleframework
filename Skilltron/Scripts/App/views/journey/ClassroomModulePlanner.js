Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ClassroomModulePlanner = React.createClass({
    propTypes: {
        modules: React.PropTypes.array,
        journeyData: React.PropTypes.object,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            modules: [],
            onCancel: Utils.emptyFn
        };
    },
    render: function () {
        var me = this;
        var multiBatchesClassrooms = this.props.modules.map(function (moduleItem) {
            var scheduleDateCollection = moduleItem.scheduleDateCollection.map(function (batchItem) {
                var batchMetaData = (batchItem.batchMetaData) ? JSON.parse(batchItem.batchMetaData) : {venue: ""};
                return (
                    <div key={batchItem.batchId} className="batch-row">
                        <SkilltronUI.util.Checkbox
                            cls={""}
                            disabled={(me.getBatchRegisterationText(batchItem).toLowerCase() === "registrations closed")}
                            checked={moduleItem.metaData.batchId === batchItem.batchId}
                            onCheckboxChange={function (isChecked) {
                                if (!isChecked) {
                                    if (batchItem.scheduledDate) { // can be null
                                        if (me.props.journeyData.isModuleTargetMonthInsideJourney(batchItem.scheduledDate)) {
                                            moduleItem.setSelectedBatchId(batchItem.batchId);
                                            moduleItem.setTargetMonth(batchItem.scheduledDate);
                                        }
                                    } else {
                                        // selecting
                                        moduleItem.setSelectedBatchId(batchItem.batchId);

                                    }
                                } else {
                                    moduleItem.setSelectedBatchId(0);
                                    moduleItem.removeMonthInfo();
                                }
                                me.setState({});
                            }}/>
                        {"{0}, {1}, {2}".format((batchItem.scheduledDate) ? batchItem.scheduledDate.format("Do MMMM h:mm A") : "Dates to be announced", (batchMetaData.venue) ? batchMetaData.venue : "", me.getBatchRegisterationText(batchItem))}
                    </div>
                );
            }, this);
            return (
                <li key={moduleItem.moduleId} className="classroom-detail">
                    <div className="module-heading">
                        <AppIcon iconCls={moduleItem.getModuleTypeIcon()} ctrCls="module-type-icon"/>
                        <div className="module-name" title={moduleItem.name}>
                            {moduleItem.name}
                        </div>
                    </div>
                    {scheduleDateCollection}
                </li>
            );
        }, this);
        // "{0} have already been added to your journey. The following {1} have multiple {2}. You can select {3} from here or select for each individual {4} later.".format(S.getLocaleText("skillDetailedView.moduletypes.live"),
        // S.getLocaleText("skillDetailedView.moduletypes.classroom"),S.getLocaleText("common.batches"),S.getLocaleText("common.batches"),S.getLocaleText("common.module"))
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="journey-planner-overlay">
                <div className="classroom-module-container">
                    <div className="journey-planner-header">
                        <AppIcon iconCls={"icon-whiteboard"} ctrCls="journey-planner-icon"/>
                        <div className="title">Journey Planner</div>
                    </div>
                    <div className="heading-text">{
                        "The following {0} has multiple {1}. You can select the {2} from here, or select for an individual program later".format(S.getLocaleText("skillDetailedView.moduletypes.classroom"), S.getLocaleText("common.batches"), S.getLocaleText("common.batch"), S.getLocaleText("common.program"))
                    }</div>
                    <ul className="class-room-wrapper">
                        {multiBatchesClassrooms}
                    </ul>
                    <div className="button-container">
                        <AppButton buttonLabel="Clear"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonData={false}
                                   clickHandler={this.clearBatchSelections}
                        />
                        <AppButton buttonLabel="Apply"
                                   buttonCls="text-uppercase action"
                                   clickHandler={this.applyBatchSelection}
                        />
                    </div>
                    <AppButton buttonCls="close-popup secondary-button"
                               clickHandler={this.clearBatchSelections}
                               buttonData={true}
                               buttonIconCls="icon-close-delete"/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    applyBatchSelection: function () {
        this.props.onCancel();
    },

    clearBatchSelections: function (e, shouldRemovePopup) {
        this.props.modules.forEach(function (moduleItem) {
            moduleItem.setSelectedBatchId(0);
            moduleItem.removeMonthInfo();
        });
        this.setState({}, function () {
            if (shouldRemovePopup) {
                this.applyBatchSelection();
            }
        });
    },

    getBatchRegisterationText: function (batch) {
        var waitlistedParticipants = [], confirmedParticipants = [],
            isOnlyWaitListAvailable = (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
        var batchRegisterationStateText = "", batchDetails = JSON.parse(batch.batchMetaData);
        batch.audienceMetaDataCollection.forEach(function (metaInfo) {
            var metaData = JSON.parse(metaInfo), participantMode = "";
            if (typeof metaData.participantMode !== "undefined") {
                participantMode = metaData.participantMode;
            }
            if (participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                confirmedParticipants.push(participantMode);
            } else if (participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING) {
                waitlistedParticipants.push(participantMode);
            }
        })
        if ((batchDetails.registrationClosingDate !== "" &&
                moment(batchDetails.registrationClosingDate).isBefore(moment())) ||
            (batch.availableEnrollmentMode === 0) ||
            (batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) ||
            (!isOnlyWaitListAvailable && (batchDetails.capacity > 0 && batchDetails.capacity <= confirmedParticipants.length)) ||
            (isOnlyWaitListAvailable && (batchDetails.waitlistCapacity > 0 && batchDetails.waitlistCapacity <= waitlistedParticipants.length))) {
            batchRegisterationStateText = "Registrations Closed";
        } else {
            if (isOnlyWaitListAvailable) {
                //enroll in waitlist
                batchRegisterationStateText = "Available as Waitlist";
            } else {
                if (batchDetails.capacity === 0 || batchDetails.capacity < confirmedParticipants.length) {
                    //seats available
                    batchRegisterationStateText = "Seats Available";
                }
            }
        }
        return batchRegisterationStateText;
    }


});
