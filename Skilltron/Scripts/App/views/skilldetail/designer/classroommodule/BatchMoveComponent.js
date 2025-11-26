import TooltipOnLargeText from "../../../../components/widgets/TooltipOnLargeText";
import { getUpdatedAudienceMeta } from "../../../../helpers/ClassroomHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.BatchMoveComponent = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ClassroomBatchoverlapMixin, SkilltronUI.mixin.ILTCustomValidationMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        batchData: React.PropTypes.object,
        currentMode: React.PropTypes.number,
        selectedUsers: React.PropTypes.array,
        onClose: React.PropTypes.func,
        onMoveCompletion: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onMoveCompletion: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            availableBatches: [],
            selectedBatchId: 0,
            learnersToAdd:[]
        }
    },

    componentDidMount: function () {
        this.getAvailableBatchToMove();
    },

    showEmptyData: function () {
        return <div
            className={"col-xs-8 col-xs-offset-2 attachments-list user-search-widget-ctr {0}".format(this.props.ctrCls)}>
            <div className={"back-button-container "}>
                <AppButton buttonCls={"close-popup-button close-icon "} buttonLabel={"+"}
                           clickHandler={this.props.onClose}/>
            </div>
            <div className={"empty-view-container"}>
                <div>{S.getLocaleText("skillDetailedView.creation.batchmoveempty")}</div>
            </div>
        </div>;
    },

    showFetchingMessage: function () {
        return <div
            className={"col-xs-8 col-xs-offset-2 attachments-list user-search-widget-ctr {0}".format(this.props.ctrCls)}>
            <div className={"back-button-container "}>
                <AppButton buttonCls={"close-popup-button close-icon "} buttonLabel={"+"}
                           clickHandler={this.props.onClose}/>
            </div>
            <div className={"empty-view-container"}>
                <div className="animated-spinner-2"/>
                <div>{S.getLocaleText("skillDetailedView.creation.fetchingbatch")}</div>
            </div>
        </div>
    },

    showData: function () {
        var batchRows = this.state.availableBatches.map(function (batch, index) {
            return this.renderBatchRow(batch, index);
        }, this);
        return <div
            className={"col-xs-8 col-xs-offset-2 attachments-list attachments-container user-search-widget-ctr"}>
            <div className={"heading"}>
                {S.getLocaleText("skillDetailedView.creation.availableBatchheading")}
                <div className={"back-button-container "}>
                    <AppButton buttonCls={"close-popup-button close-icon "} buttonLabel={"+"}
                               clickHandler={this.props.onClose}/>
                </div>
            </div>
            <Scrollbars className={"attachment-list-scrollbar"}>
                <div className={"batches-heading"}>
                    <div className={"batch-move-btn  col-xs-1"}>
                    </div>
                    <div className={"batch-name col-xs-3"}>
                        {S.getLocaleText("skillDetailedView.creation.batchNamePlaceholder")}
                    </div>
                    <div className={"batch-date  col-xs-3"}>
                        {S.getLocaleText("skillDetailedView.creation.dateslabel")}
                    </div>
                    <div className={"batch-venue  col-xs-3 "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField")}
                    </div>
                    <div className={"batch-seats  col-xs-2"}>
                        {S.getLocaleText("skillDetailedView.creation.availableseats")}
                    </div>
                </div>
                <div className={"attachment-files"}>
                    {batchRows}
                </div>
            </Scrollbars>
            <div className={"action-buttons"}>
                    <AppButton buttonCls={"move-btn secondary-button"} buttonLabel={"common.closeButton"}
                               clickHandler={this.props.onClose}/>
                    <AppButton buttonCls={"move-btn"}
                               buttonLabel={S.getLocaleText("skillDetailedView.listing.moveText")}
                               disabled={this.state.selectedBatchId === 0}
                               clickHandler={this.moveUsersToBatch.bind(null, true, false)}/>
            </div>
            {this.renderOverlapConfirmationAlert()}
            {this.renderValidationConfirmationAlert()}
        </div>
    },

    getAvailableBatchToMove: function () {
        var me = this;
        var getAvailableBatchOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getAvailableBatches?moduleId={0}&batchId={1}&currentMode={2}".format(this.props.moduleData.moduleId, this.props.batchData.batchId, this.props.currentMode)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var batches = JSON.parse(response);
                me.setState({
                    availableBatches: batches,
                    loadingState: batches.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getAvailableBatchOperation.submitRequest();
    },

    renderBatchRow: function (batch, index) {
        var disableCls = "";
        var needToCheckCapacity = false;
        if (this.props.currentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
            if (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                needToCheckCapacity = parseInt(batch.capacity) > 0;
            } else {
                needToCheckCapacity = parseInt(batch.waitlistCapacity) > 0;
            }
        } else {
            if (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                needToCheckCapacity = parseInt(batch.capacity) > 0;
            } else {
                needToCheckCapacity = parseInt(batch.waitlistCapacity) > 0;
            }
        }
        if ((needToCheckCapacity && batch.availableSeats < this.props.selectedUsers.length)) {
            disableCls = " disable-edit";
        }

        var batchDatesString = "-";
        if (batch.startDate !== "" && batch.endDate !== "") {
            var startDate = moment(batch.startDate);
            var endDate = moment(batch.endDate);
            batchDatesString = "{0} to {1}".format(startDate.format("DD MMM, Y hh:mm a"),
                endDate.format("DD MMM, Y hh:mm a"));
        }
        var availableSeatText = "";
        if (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
            if (parseInt(batch.capacity) > 0) {
                availableSeatText = batch.availableSeats;
            } else {
                availableSeatText = S.getLocaleText("skillDetailedView.creation.unlimitedlabel");
            }
        } else {
            if (parseInt(batch.waitlistCapacity) > 0) {
                availableSeatText = S.getLocaleText("skillDetailedView.creation.waitlistseats").format(batch.availableSeats);
            } else {
                availableSeatText = S.getLocaleText("skillDetailedView.creation.unlimitedwaitlist");
            }
        }

        let isLastElement = index === this.state.availableBatches.length-1;
        return (
            <li
                className={"list-item attachment-item batch-row" + disableCls}
                key={batch.batchId}
            >
                <div className={"batch-move-btn  col-xs-1"}>
                    <SkilltronUI.util.Checkbox
                        onCheckboxChange={this.setSelectedBatch}
                        data={batch}
                        checked={this.state.selectedBatchId === batch.batchId}
                    />
                </div>
                <div className={"batch-name col-xs-3"}>
                    <TooltipOnLargeText
                        ctrCls="black-tooltip"
                        textCls="truncate"
                        message={batch.batchName}
                        position={isLastElement ? "top" : "bottom"}
                    />
                </div>
                <div className={"batch-date  col-xs-3"}>{batchDatesString}</div>
                <div className={"batch-venue  col-xs-3"}>
                    <TooltipOnLargeText
                        ctrCls="black-tooltip"
                        textCls="truncate"
                        message={batch.venue ? batch.venue : "-"}
                        position={isLastElement ? "top" : "bottom"}
                    />
                </div>
                <div className={"batch-seats  col-xs-2"}>
                    {availableSeatText}
                </div>
            </li>
        );
    },

    setSelectedBatch: function (isChecked, e, selectedBatch) {
        this.setState({
            selectedBatchId: selectedBatch.batchId
        });
    },

    removeOverlapsAndEnroll: function () {
        var overlappingUserIds = this.state.overlapRecords.map(function (record) {
            return record.userId;
        });
        this.props.selectedUsers = this.props.selectedUsers.filter(function (learner) {
            return !overlappingUserIds.contains(learner.userId);
        });
        this.hideOverlapConfirmation();
        this.moveUsersToBatch(false);
    },

    removeUnApprovedUsersAndEnroll:function () {
        var batchToCreate = Object.assign({}, this.props.batchData);
        batchToCreate.batchParticipants = this.props.selectedUsers.filter(function (learner) {
            return !this.state.customValidationErrorObject.bannedUserIds.contains(learner.userId);
        },this);
        this.hideValidationConfirmation();
        this.moveUsersToBatch(true);
    },

    enrollAll: function () {
        this.hideOverlapConfirmation();
        this.moveUsersToBatch(false);
    },

    moveUsersToBatch: function (checkOverlaps,isReRender=true) {
        var batchToMove = this.state.availableBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId
        }, this);
        var me = this;
        var batchToMoveParticipants=[],selectedUsers=[],filteredSelectedUsers=[],existingUsers=[];
        var batchParticipants=batchToMove?.batchParticipants?.map(function(item){return item.user_Id});
        selectedUsers=this.props.selectedUsers?.map(function(user){return user.participantId});
        if(batchToMove.batchId === this.props.batchData.batchId)
        {
            checkOverlaps = false;
            if (this.props.currentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                participantMode = Skilltron.model.skill.SkillModule.ParticipantMode.WAITING;
            } else {
                participantMode = Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED;
            }
        }
        else{
            batchToMoveParticipants=batchParticipants
        }
        var result=selectedUsers?.filter((item)=> !batchToMoveParticipants?.includes(item));
        if(result?.length>0)
        {
           filteredSelectedUsers=this.props.selectedUsers.filter( 
               val=>result.includes(val.participantId)
            );
            me.setState({
               learnersToAdd :filteredSelectedUsers
            })
        }
        if(filteredSelectedUsers?.length>0)
        {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.moveinprogress")});
        }
        var batchParticipants = [];
        var userIds = [];
        var participantMode = batchToMove.availableEnrollmentMode;
        
            filteredSelectedUsers?.forEach(function (user) {
            var moduleAudience = {
                UserId: user.userId,
                participantId: user.userId,
                moduleId: this.props.moduleData.moduleId,
                batchId: batchToMove.batchId,
                participantMode: participantMode,
                currentBatchId: this.props.batchData.batchId
            };
            userIds.push(user.userId);
            
            var metaInfo = JSON.parse(user.metaInfo);
            metaInfo.additionalBatches = getUpdatedAudienceMeta(metaInfo,this.props.batchData?.batchId);
            metaInfo.participantMode = participantMode;
            metaInfo.batchId = parseInt(batchToMove.batchId);
            moduleAudience.metaInfo = JSON.stringify(metaInfo);
            batchParticipants.push(moduleAudience);
        }, this);
        existingUsers=selectedUsers?.filter((item)=>batchToMoveParticipants?.includes(item));
        if(existingUsers?.length>0 && !isReRender)
        {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"present-user-overlay" +
            " full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                 messageText={<div
                                                                     className={"present-user-list"}>
                                                                     <div className={"error-message"}>
                                                                         {S.getLocaleText("skillsView.errorMessage.moveUsersError")}
                                                                     </div>
                                                                 </div>} displayNoButton={false}
                                                                 yesButtonText={S.getLocaleText("common.okayButton")}
                                                                 onSubmit={function () {
                                                                     Skilltron.app.AppHelper.hideUserAlert();
                                                                 }}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
        if(batchParticipants.length==0)
        {
            this.props.onClose();
        }
       }
       if(batchParticipants.length>0)
       {
        var changeAudienceBatchOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/changeAudienceBatch?checkOverlaps={0}".format(checkOverlaps)),
            parameterString: JSON.stringify(batchParticipants),
            callback: function (response) {
                var apiResponse = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (apiResponse === true) {
                    me.props.onMoveCompletion(batchToMove.batchId, participantMode, userIds);
                } else if ((Array.isArray(apiResponse) && (apiResponse.length > 0 && typeof (apiResponse[0].batchId) !== "undefined")) || apiResponse.isCustomValidationFailed) {
                    var data = JSON.parse(response);
                    if (data.isCustomValidationFailed) {
                        me.setState({
                            showValidationAlert: true,
                            customValidationErrorObject: data.customValidationErrorObject
                        });
                    } else if (data !== true) {
                        var overlapRecords = data.map(function (user) {
                            user.userFields.forEach(function (field) {
                                user[field.fieldName] = field.fieldValue;
                            });
                            return user;
                        });
                        me.setState({
                            showOverlapConfirmation: true,
                            overlapRecords: overlapRecords
                        });
                    }
                } else {
                    var names = apiResponse.map(function (user) {
                        return user.userFullName;
                    });
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"present-user-overlay" +
                        " full-app-overlay"}>
                            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"add-team-alert"}
                                                                             messageText={<div
                                                                                 className={"present-user-list"}>
                                                                                 <div className={"error-message"}>
                                                                                     {S.getLocaleText("skillsView.errorMessage.movePresentError")}
                                                                                 </div>
                                                                                 <div className={"user-list"}>
                                                                                     {names.join(", ")}
                                                                                 </div>
                                                                             </div>} displayNoButton={false}
                                                                             yesButtonText={S.getLocaleText("common.okayButton")}
                                                                             onSubmit={function () {
                                                                                 Skilltron.app.AppHelper.hideUserAlert();
                                                                             }}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                    });
                    var nonDeletableUserIds = apiResponse.map(function (user) {
                        return user.userId;
                    });
                    userIds = userIds.filter(function (userId) {
                        return !nonDeletableUserIds.contains(userId);
                    });
                    me.props.onMoveCompletion(batchToMove.batchId, participantMode, userIds);
                }
            }
        });
        changeAudienceBatchOperation.submitRequest();
    }
}

});
