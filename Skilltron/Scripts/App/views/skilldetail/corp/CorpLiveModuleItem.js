import {setRefreshSkill} from "../../../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

const CorpLiveModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        componentCls: React.PropTypes.string,
        skillId: React.PropTypes.number,
        moduleData: React.PropTypes.object.isRequired,
        selectable: React.PropTypes.bool,
        editable: React.PropTypes.bool,
        onModuleEdit: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        dependentModules: React.PropTypes.array,
        userContext: React.PropTypes.number,
        onModuleMoved: React.PropTypes.func,
        isLoading: React.PropTypes.bool,
        fromSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            editable: false,
            componentCls: "",
            onModuleEdit: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleMoved: Utils.emptyFn,
            isLoading: false,
            fromSearchView: false
        };
    },

    getInitialState: function () {
        return {
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false,
            displayTransientCopiedMessage: false,
            showNotifyOptions: false,
            scheduledDate: "",
            sessionDuration: "",
            learnerCount: 0,
            sessionPresenterId: 0,
            isLiveNow:false

        };
    },

    // Implemented to parse and use metaInformation inside moduleData
    componentWillMount: function () {
        if (this.state.moduleData.metaInformation && this.state.moduleData.metaInformation.length > 0) {
            var meta = JSON.parse(this.state.moduleData.metaInformation);

            this.setState({
                scheduledDate: meta.scheduledDate,
                sessionDuration: meta.sessionDuration || "",
                learnerCount: meta.learnerCount || 0,
                sessionPresenterId: meta.sessionPresenterId || this.state.sessionPresenterId
            });
        }
    },

    componentDidMount: function () {
        if(Skilltron.model.User.isTeacher(this.props.userContext)){
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }

        /**
         *  COMMENTING OUT SINCE this.state.participants IS NOT USED WHICH IS POPULATED IN THE CALLBACK.
         *
        // if learnercount (ie invitee count) on the Live Module is greater than 0, then fetch the participants
        // info which will needed when modifying the invitees
        if (this.state.learnerCount > 0 && this.state.viewMode !== 2) {
            // Get all learners invited for this live module at present
            var me = this;
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), participants = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            participants.push(new Skilltron.model.User(learner));
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        participants: participants
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
        */
    },

    componentWillUnmount: function () {
        if(Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }
    },

    render: function () {
        var onModuleSelection = this.props.selectable ? this.navigateToLiveModuleView : Utils.emptyFn;
        if (this.state.isLiveNow) {
            onModuleSelection = Utils.emptyFn;
        }
        return (
            <div className="new-live-module-card-container corp-module-card-container">
                <SkilltronUI.view.skilldetail.CorporateTrainerModuleItem
                    ref="card"
                    key={this.props.moduleData.moduleId}
                    editable={this.props.editable}
                    skillId={this.props.skillId}
                    dependentModules={this.props.dependentModules}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={this.props.moduleData}
                    getOptionsList={this.getOptionsForLiveModule}
                    onModuleClick={onModuleSelection}
                    learnerCount={this.state.learnerCount}
                    sessionDuration={this.state.sessionDuration}
                    setActiveModule={this.props.setActiveModule}
                    itemIndex={this.props.itemIndex}
                    activeModule={this.props.activeModule}
                    isLoading={this.props.isLoading}
                    onModuleDelete={this.props.onModuleDelete}
                    fromSearchView={this.props.fromSearchView}
                    isLiveNow={this.state.isLiveNow}
                />
                {this.renderOverlay()}
            </div>
        )

    },

    displayCopyConfirmationButtons: function () {

        return (
            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box default-confirm-box"}
                                                             displayNoButton={true}
                                                             yesButtonText={S.getLocaleText("common.yesButton")}
                                                             noButtonText={S.getLocaleText("common.noButton")}
                                                             onSubmit={this.proceedModuleCopy}
                                                             onCancel={this.hideLiveModuleButtons}
                                                             messageText={S.getLocaleText("skillDetailedView.listing.wantToCloneModule")}/>);

    },

    proceedModuleCopy: function (e) {
        e.stopPropagation();
        this.setState({
            showCopyConfirmationButtons: false,
            showOverlay: false
        }, function () {
            this.onModuleCopy(this.state.moduleData.moduleId, this.state.moduleData.name);
        });
    },

    clearCacheOnModuleAndSkills() {
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    onModuleCopy: function (moduleId, moduleName) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.cloneLiveModuleInProgress").format(moduleName)});
        var me = this;
        var copyModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/copyLiveModule/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.clearCacheOnModuleAndSkills();
                var newModule = JSON.parse(data);
                if (newModule) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.listing.clonerenamemessage").format(moduleName),
                        okButtonClickHandler: function () {
                            Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(me.props.moduleData.skillId, newModule.moduleId));
                        }
                    });
                }
            }
        });
        copyModuleOperation.submitRequest();
    },

    hideLiveModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showOverlay: false,
            showCopyConfirmationButtons: false
        });
    },

    checkAndIndicateClassInProgress: function (listofSessions) {
        listofSessions = listofSessions || [];
        var liveSessionIds = listofSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.props.moduleData.moduleId)) {
            return;
        }
        this.props.moduleData.setLiveNow(true);
        this.setState({
            isLiveNow: true
        });
    },

    checkAndRemoveClassInProgress: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        var liveSessionIds = lessonIdsOfLiveSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.props.moduleData.moduleId)) {
            return;
        }
        this.setState({
            isLiveNow: false
        });
    },

    renderOverlay: function () {
        return this.state.showOverlay ?
            (<div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    {this.state.showDeleteConfirmation ? this.renderNewDeleteConfirmation() : ""}
                    {this.state.showCopyConfirmationButtons ? this.displayCopyConfirmationButtons() : ""}
                </SkilltronUI.util.LocalizedOverlay>
            </div>) : "";
    },

    onDeleteSubmit: function () {
        this.hideDeleteConfirmation();
        this.props.onModuleDelete(this.props.moduleData.moduleId);
    },

    renderNewDeleteConfirmation: function () {
        return (<SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.delete")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 onSubmit={this.onDeleteSubmit}
                                                                 onCancel={this.hideDeleteConfirmation}
                                                                 messageText={S.getLocaleText("skillDetailedView.listing.wantToDeleteModule")}/>);

    },

    hideDeleteConfirmation: function (e) {
        if (e) {
            e.nativeEvent.stopImmediatePropagation();
            e.preventDefault();
            e.stopPropagation();
        }
        this.setState({
            showDeleteConfirmation: false,
            showOverlay: false
        });
    },

    getOptionsForLiveModule: function () {
        if (!this.props.user.canScheduleLiveModules() || !this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            return "";
        }
        var optionsList = [];
        var isExternalProvider = this.props.moduleData.isExternalProvider();
        var triggerCopy = isExternalProvider ? Utils.emptyFn : this.triggerModuleCopy;
        var isCompletedLiveModule = true;
        if(this.props.moduleData.isExternalProvider() || !this.props.moduleData.isCompletedLiveModule() ){
            isCompletedLiveModule = false;
        }
        var deleteModuleClickHandler = isCompletedLiveModule ? this.showCompletedLiveModuleNotAllowToDeleteInfo : this.showDeleteConfirmation;
        if (this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            optionsList.push(<li key="2" className="option-item list-group-item"
                                 onClick={deleteModuleClickHandler}>{S.getLocaleText("common.delete")}</li>);
            optionsList.push(<li key="3" className={"option-item list-group-item {0}".format(isExternalProvider ? "disabled" : "")}
                                 onClick={triggerCopy}>{S.getLocaleText("skillDetailedView.listing.cloneText")}</li>);
        }
        return (
            <ul className={"options-list list-group"} ref="optionsList">
                {optionsList}
            </ul>
        )
    },

    showCompletedLiveModuleNotAllowToDeleteInfo: function () {
        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.listing.completedLiveModuleNotAllowToDeleteMsg")});
    },

    triggerModuleCopy: function () {
        this.setState({
            showOverlay: true,
            showCopyConfirmationButtons: true
        });
    },


    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.refs.card.collapseOptions(e);
        this.setState({
            showDeleteConfirmation: true,
            showOverlay: true
        });
    },


    navigateToLiveModuleView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.moduleData.skillId, this.state.moduleData.moduleId));
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})

SkilltronUI.view.skilldetail.corp.CorpLiveModuleItem = connect(null, mapDispatchToProps)(CorpLiveModuleItem);
