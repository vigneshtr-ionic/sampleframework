import { connect } from 'react-redux';
import LearningProgressWidgetHelper from "../../../helpers/LearningProgressWidgetHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.learnerCourses");

const LearnerCoursesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        moduleCategoryState: React.PropTypes.number
    },

    getInitialState: function () {
        var courseMessages = {};
        switch (this.props.moduleCategoryState) {
            case Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES:
            default:
                courseMessages.loadingMessage = S.getLocaleText("completedCoursesView.loadingMessage");
                courseMessages.emptyMessage = S.getLocaleText("completedCoursesView.emptyMessage");
                courseMessages.popupTitle = S.getLocaleText("completedCoursesView.popupTitle");
                break;
            case Skilltron.model.ModuleCategoryStates.ENROLLED_MODULES:
                courseMessages.loadingMessage = S.getLocaleText("enrolledCoursesView.loadingMessage");
                courseMessages.emptyMessage = S.getLocaleText("enrolledCoursesView.emptyMessage");
                courseMessages.popupTitle = S.getLocaleText("enrolledCoursesView.popupTitle");
                courseMessages.orderedTitle = S.getLocaleText("enrolledCoursesView.orderedTitle");
                break;
            case Skilltron.model.ModuleCategoryStates.MISSED_MODULES:
                courseMessages.loadingMessage = S.getLocaleText("missedCoursesView.loadingMessage");
                courseMessages.emptyMessage = S.getLocaleText("missedCoursesView.emptyMessage");
                courseMessages.popupTitle = S.getLocaleText("missedCoursesView.popupTitle");
                break;
        }
        this.courseMessages = courseMessages;
        return {
            learnerCourseList: []
        };
    },

    componentDidMount: function () {
        var me = this, apiUrl;
        if (this.props.moduleCategoryState === Skilltron.model.ModuleCategoryStates.MISSED_MODULES) {
            apiUrl = "api/module/getMissedModulesDetail";
        }
        else {
            apiUrl = "api/module/getCompletedModulesDetail?getCompletedModules={0}".format(this.props.moduleCategoryState === Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES ? "true": "false");
        }
        const timeFilterParams = {
            fromTimePeriod: this.props.fromTimePeriod,
            toTimePeriod: this.props.toTimePeriod
        }
        const serviceUrl = LearningProgressWidgetHelper.withTimePeriodParams(Skilltron.app.AppHelper.getServerUrl(apiUrl),timeFilterParams)
        var getLearnerModuleList = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                me.processLearnerModulesData(response);
            }
        });
        getLearnerModuleList.submitRequest();
    },

    processLearnerModulesData: function (learnerCourseList) {
        var me = this;
        learnerCourseList = learnerCourseList.map(function (course) {
            return new Skilltron.model.skill.LearnerSkillModule(course);
        }, this);
        if (this.props.moduleCategoryState !== Skilltron.model.ModuleCategoryStates.MISSED_MODULES) {
            var learnerCourseItems = [];
            learnerCourseList.forEach(function (module) {
                module.setAllLearnerModules(learnerCourseItems);
                learnerCourseItems.push(module);
            });
        }
        if (this.props.user.isLiveFeatureEnabled()) {
            var updateConcludedModulesOnState = function (updatedLearnerCourseList) {
                me.sortLearnerCourseList(updatedLearnerCourseList);
            };
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails(Skilltron.model.User.isTeacher(this.props.userContext),
                learnerCourseList, updateConcludedModulesOnState);
        }
        else {
            this.sortLearnerCourseList(learnerCourseList);
        }
    },

    sortLearnerCourseList: function (sortLearnerCourseList) {
        sortLearnerCourseList.sort(function (valueN, valueNPlusOne) {
            var valueOne = new Date(valueN.publishDate);
            var valueTwo = new Date(valueNPlusOne.publishDate);
            return valueTwo - valueOne;
        });
        this.setState({
            learnerCourseList: sortLearnerCourseList,
            loadingState: sortLearnerCourseList.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
        });
    },

    showFetchingMessage: function () {
        return (
            <div className="loading-view">
                <div className="loading-spinner"></div>
                <div className="status-message">
                    {this.courseMessages.loadingMessage}
                </div>
            </div>
        );
    },

    showEmptyData: function () {
        return (
            this.renderLearnerCourses(
                <SkilltronUI.util.EmptyDataView ctrCls="courses-empty-view" iconCls="icon-user"
                                                displayMsg={this.courseMessages.emptyMessage}/>)
        );
    },

    showData: function () {
        var completedCourses = this.state.learnerCourseList.map(function (module, index) {
            var showUnEnrolledButton = false, moduleItemClick = this.closeListAndProceedToModuleItem, ctrCls = "", canAccessModule = true;
            switch (this.props.moduleCategoryState) {
                case Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES:
                default:
                    showUnEnrolledButton = module.isUserSelfEnrolledToModule();
                    if (module.isClassRoomModule()) {
                        showUnEnrolledButton = false; // Since Learners cannot unenroll from Completed ILTs
                    }
                    ctrCls = "completed-courses";
                    break;
                case Skilltron.model.ModuleCategoryStates.ENROLLED_MODULES:
                    if (module.isSelfPaced()) {
                        var due = moment(module.moduleDueDate),todayMoment = moment();
                        var metaInformation = module.metaInformation ? JSON.parse(module.metaInformation) : {};
                        if (metaInformation.isDueLockNeeded && (module.moduleDueDate != null && (moment(due).isBefore(todayMoment)))) {
                            module.isAccessible = false;
                            moduleItemClick = Utils.emptyFn;
                        }
                    }
                    ctrCls = "enrolled-courses";
                    break;
                case Skilltron.model.ModuleCategoryStates.MISSED_MODULES:
                    ctrCls = "missed-courses";
                    canAccessModule = false;
                    moduleItemClick = Utils.emptyFn;
                    break;
            }
            return (
                <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                           ctrCls={ctrCls}
                                                           renderLoadingItem={false}
                                                           moduleData={module} isDueDateNeeded={true}
                                                           canAccessModule={canAccessModule}
                                                           isProgressBarNeeded={this.props.moduleCategoryState === Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES}
                                                           isStatusInfoNeeded={false}
                                                           showUnEnrolledButton={showUnEnrolledButton}
                                                           onUnEnrolling={this.unEnrollingFromModule}
                                                           isTypeDurationNeeded={this.props.moduleCategoryState === Skilltron.model.ModuleCategoryStates.ENROLLED_MODULES}
                                                           onModuleItemClick={moduleItemClick}
                                                           key={index}
                />

            );
        }, this);
        return (
            this.renderLearnerCourses(completedCourses)
        );
    },

    closeListAndProceedToModuleItem: function () {
        Skilltron.app.AppHelper.hideUserAlert();
    },

    renderLearnerCourses: function (content) {
        var enrolledCls = this.courseMessages.orderedTitle ? "enrolled-head" : "";
        return (
            <div className={"bg-overlay"}>
                <div className={"learner-courses-list-visible"}>
                    <div className="header-row">
                        <div className={"head-name " + enrolledCls}>
                            {this.courseMessages.popupTitle}
                            {this.courseMessages.orderedTitle && <div className="ordered-name">{this.courseMessages.orderedTitle}</div>}
                        </div>                        
                        <AppButton
                            buttonIconCls={"icon-close-delete"}
                            clickHandler={this.closeLearnerCourseView}
                            buttonLabel=""
                            buttonCls="btn-close"
                        />
                    </div>
                    <Scrollbars> {content} </Scrollbars>
                </div>
            </div>
        );
    },

    closeLearnerCourseView: function () {
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_COMPLETED_COURSES_LIST_DISPLAY);
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_ENROLLED_COURSES_LIST_DISPLAY);
        Skilltron.app.AppHelper.hideUserAlert();
    },

    unEnrollingFromModule: function (moduleId) {
        var modules = this.state.learnerCourseList;
        var unEnrolledIndex = modules.findIndex(function (module) {
            return module.moduleId == moduleId;
        }, this);
        modules.splice(unEnrolledIndex, 1);
        this.setState({
            learnerCourseList: modules
        });
    }
});
const mapStateToProps = (state) => {
    const { fromTimePeriod,toTimePeriod, selectedFilterValue } = state.learningProgressWidgetReducer;
    
    return { fromTimePeriod,toTimePeriod, selectedFilterValue }
}

SkilltronUI.view.corporate.learnerCourses.LearnerCoursesView = connect(mapStateToProps, null)(LearnerCoursesView);