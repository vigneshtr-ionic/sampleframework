import("./non-critical-post-login-chunk")

// UI Views - Can be loaded on demand

console.log("post-login-modules.js load started");

window.ReactCSSTransitionGroup = require("react-addons-css-transition-group");
window.profanity = require("profanity-hindi");
window.Sortable = require("../Libraries/sortable/Sortable.min.js");
require("../Libraries/sortable/react-sortable-mixin.js");

window.screenfull = require("screenfull"); //https://github.com/sindresorhus/screenfull.js
window.rome = require("rome");
window.Cropper = require("cropperjs");
window.Fullcalendar = require("fullcalendar");

window.Howl = require('howler').Howl; //https://www.npmjs.com/package/howler
window.RangeSlider = require('react-rangeslider').default;

//draft.js
window.Draft = require("draft-js");
window.DraftEditor = require("draft-js-plugins-editor");
window.createInlineToolbarPlugin = require("draft-js-inline-toolbar-plugin");
window.draftJsButtons = require("draft-js-buttons");
window.DraftJsButtonPlugin = require("draft-js-buttons-plugin");
window.draftJsColorPicker = require("draft-js-color-picker-plugin");
window.SwipeableViews = require("react-swipeable-views").default;
window.DraftConvert = require("draft-convert");

window.YoutubePlayer = require('react-youtube').default;

window.Draggable = require("react-draggable");
window.Sticky = require("react-sticky-el");
window.Linkify = require("linkifyjs/react");

//QR Code Generator
window.QRCode = require("qrcode.react");

//custom week view for training calendar mobile view.
require("../Libraries/fullcalendar/fullcalendarMobileView.js");

//Typeform
window.TypeformEmbed = require("react-typeform-embed").ReactTypeformEmbed;

// App Base
window.Resumablejs = require("../Libraries/resumablejs/resumable.js");

/**
 * Mixins
 */
require("../App/components/mixins/EditableItemPatternMixin");
require("../App/components/mixins/ActivityAnalyticsCaptureMixin");
require("../App/components/mixins/TimeDurationTabsMixin");
require("../App/components/mixins/UIStateMixin");
require("../App/components/mixins/SearchWidgetUdfRefreshMixin");
require("../App/components/mixins/LiveModuleActiveMixin");
require("../App/components/mixins/InActiveActivityTrackerMixin");
require("../App/components/mixins/LiveModuleValidationMixin");
require("../App/components/mixins/ContentFileDownloadMixin");
require("../App/components/mixins/WidgetScrollMixin");
require("../App/components/mixins/OptimizedListingMixin");
require("../App/components/mixins/ProgressExportMixin");
require("../App/components/mixins/ProgressExportMixinForMicroService");
require("../App/components/mixins/ProgressOperationMixin");
require("../App/components/mixins/ModuleMoveMixin");
require("../App/components/mixins/SessionPersisterMixin");
require("../App/components/mixins/ClassroomBatchoverlapMixin");
require("../App/components/mixins/ILTCustomValidationMixin");
require("../App/components/mixins/ActivityViewControlsMixin");
require("../App/components/mixins/LogglyMixin");
require("../App/components/mixins/MSAuthenticationMixin");
require("../App/components/mixins/GMeetAuthenticationMixin");
require("../App/components/mixins/ExternalAuthenticationMixin");
require("../App/components/mixins/LXPTrainerViewNavigationMixin");

/**
 * Enums
 */
require("../App/model/enum/ColumnTypesEnum");
require("../App/model/enum/FilterFacetTypesEnum");
require("../App/model/enum/SortOrderEnum");
require("../App/model/enum/SearchSortTypes");
require("../App/model/enum/ArtifactViewSourceEnum");
require("../App/model/enum/UserAdministrationViewTypes");
require("../App/model/enum/DateFilterOptionTypes");
require("../App/model/enum/BuzzSharePreferenceTypes");
require("../App/model/enum/CoachingPeopleTypes");
require("../App/model/enum/LeaderboardFilterTypes");
require("../App/model/enum/LiveSessionCompletionStatus");
require("../App/model/enum/PositionTypes");
require("../App/model/enum/PagingType");
require("../App/model/enum/BackNavDisplayType");
require("../App/model/enum/ModuleCompletionStates");
require("../App/model/enum/ModuleCategoryStates");
require("../App/model/enum/MyTeamMemberEventTypes");
require("../App/model/enum/PlatformHelpVideoLinks");
require("../App/model/enum/FileTypes.js");
require("../App/model/enum/EntityContextTypes.js");
require("../App/model/enum/RecommendationCategories.js");
require("../App/model/enum/EmailTypes.js");
require("../App/model/enum/ModuleActionTypes.js");
require("../App/model/enum/ProctoredVerificationStatus.js");
require("../App/model/enum/SkillUsersManagementErrorTypes.js");
require("../App/model/enum/TeamCreationTypes.js");
require("../App/model/enum/ModuleAccessibilityErrorTypes.js");
require("../App/model/enum/LoggerTypes");
require("../App/model/enum/SearchVersions");
require("../App/model/enum/ApprovalWorkflowEnum");
require("../App/model/enum/VersionModalViewType");
require("../App/model/enum/VersionTrainerOptionType");
require("../App/model/enum/VersioningSettingType");
// App components - First
require('../App/components/ExportButton.js');
require("../App/components/BreadCrumb.js");
require("../App/components/PlatformHelpTrigger");
require("../App/components/ResumableJS.js");
require("../App/components/VideoUploadProcessor.js");
require("../App/components/AnimatedCounter.js");
require("../App/components/inputcontrols/ActionInput");
require("../App/components/inputcontrols/AutoSuggestSelector");
require("../App/components/inputcontrols/UserImportButton");
require("../App/components/inputcontrols/UserSearchFilter");
require("../App/components/inputcontrols/RadioGroup");
require("../App/components/inputcontrols/DateTimePicker");
require("../App/components/inputcontrols/Dropdown");
require("../App/components/inputcontrols/VirtualizedDropdown");
require("../App/components/inputcontrols/ExpandingTextArea.js");
require("../App/components/inputcontrols/EditableExpandingTextAreaControl.js");
require("../App/components/inputcontrols/ImageSelectorAndCropper");
require("../App/components/inputcontrols/LocalFileSelector");
require("../App/components/inputcontrols/NumericFilter");
require("../App/components/inputcontrols/RequiredField");
require("../App/components/inputcontrols/ExpandingSearchBox");
require("../App/components/VirtualizedList");
require("../App/components/IFrameLoader");
require("../App/components/LoadingMore.js");
require("../App/components/CollapsibleTopBar.js");
require("../App/components/CollapsibleLearnerTopBar.js");
require("../App/components/ContainerWithSidebar.js");
require("../App/components/TabbedComponent.js");
require("../App/components/PendingSurveys.js");
require("../App/components/FeaturesWalkThrough.js");
require("../App/components/ArtifactView.js");
require("../App/components/UserConfirmationAlert");
require("../App/components/Toast.js");
require("../App/components/CopyToClipBoard.js");
require("../App/components/FilterHelper.js");
require("../App/components/ScoreMeter.js");
require("../App/components/widgets/AddNewObject.js");
require("../App/components/widgets/UserSelectionWidget.js");
require("../App/components/widgets/AddYourFirst.js");
require("../App/components/widgets/AnalyticsRankingWidget");
require("../App/components/widgets/UserListingWidget");
require("../App/components/widgets/UserDataReport");
require("../App/components/widgets/UserLeaderboardLogsView");
require("../App/components/widgets/ReportWidget");
require("../App/components/widgets/UserListItem");
require("../App/components/widgets/CategorizedUserListingWidget");
require("../App/components/widgets/ChevronDisplay");
require("../App/components/widgets/DueDateStatusDisplay");

require("../App/components/widgets/PeerBenchmarkWidget.js");
require("../App/components/widgets/ModuleDueDateChecker.js");
require("../App/components/widgets/ScalarDisplay.js");
require("../App/components/widgets/Scroller");
require("../App/components/widgets/CountDownTimer.js");
require("../App/components/widgets/AdvancedSelectOptionRenderer.js");
require("../App/components/widgets/CompetencyLevelMapperForLearner.js");
require("../App/components/widgets/TimeDurationSelectionTabs.js");
require("../App/components/widgets/ProgressDisplayElement.js");
require("../App/components/widgets/GameinarWidget");
require("../App/components/CalendarDay");
require("../App/components/DraggableComponent.js")

require("../App/components/BackNavigationControl.js");
require("../App/components/widgets/SearchWidget");
require("../App/components/widgets/SearchWidgetV2");
require("../App/components/widgets/GridWidget");
require("../App/components/widgets/TrainingCalendarWidget");
require("../App/components/widgets/LiveModuleActivitySwitching");
require("../App/components/widgets/VideoOverlayQuizQuestion.js");
require("../App/components/widgets/ImaginarySeekbar.js");
require("../App/components/widgets/UserProfileDocumentViewer");
require("../App/components/widgets/ShowMoreWidget");
require("../App/components/widgets/Tooltip");
require("../App/components/widgets/TooltipOnLargeText");
require("../App/components/CascadingUserDefinedFieldsSelector");
require("../App/components/GooglePlaceSearch");
require("../App/components/ThumbnailImage");
require("../App/components/Banner");
require("../App/components/inputcontrols/SelectDropDown");
require("../App/components/InfoIconTooltip");
require("../App/components/NewTag");

// Modals
require("../App/components/modals/GenericConfirmationModal.js")

// program listing

require("../App/model/program/program");
require("../App/views/programs/ProgramListing");
require("../App/views/programs/ProgramsView");
require("../App/views/programs/CorpProgramsView");
require("../App/views/programs/ProgramCreationHelper");
require("../App/views/programs/ProgramUserBarView");
require("../App/views/programs/ProgramUserListing");
require("../App/views/programs/ProgramAnalyticsView");
require("../App/views/programs/ProgramFeedbackView");
require("../App/views/programs/BatchLevelFeedbackView");
require("../App/views/programs/ProgressReportView");
require('../App/views/StudentLiveAnalyticsView.js');
require('../App/views/programs/CorporateTrainerProgramItem');

// Skill listing
require("../App/model/skill/Skill");
require("../App/model/skill/ExplorableSkill");
require("../App/model/analytics/LearnerModuleCompletion");
require("../App/model/analytics/RankingModelItem");
require("../App/model/analytics/SkillLevelAnalytics");
require("../App/model/skill/ReporteesCompetencyMapModel");
require("../App/views/skills/SkillCreationHelper");
require("../App/views/skills/SkillListing.js");
require("../App/views/skills/CorporateTrainerSkillItem.js");
require("../App/views/skills/SkillMigrationView");
require("../App/views/skills/analytics/LearnerModuleCompletionDetails");
require("../App/views/skills/analytics/SkillLevelAnalyticsDisplay");
require("../App/views/skills/MyTodoListing");
require("../App/views/skills/SkillsView.js");
require("../App/views/skills/CorpSkillsView.js");
require("../App/views/skills/TeamCategoryCardView");
require("../App/views/skills/ManagerReporteesTracker.js");
require("../App/views/skills/analytics/SkillLevelAnalyticsDashboard");
require("../App/views/skills/analytics/ModuleCompletionAnalyticsDisplay");
require("../App/views/skills/analytics/LearnerActivityRatesDisplay");
require("../App/views/skills/analytics/ModulesBreakupDisplay");
require("../App/views/skills/analytics/BuzzAnalyticsForSkill");
require("../App/views/skills/analytics/ModulesBreakupDetails");

require("../App/model/enum/StockImages");
require("../App/views/exploration/LearningPartnersExplorationItemView");
require("../App/views/exploration/ModuleSearchControl");
require("../App/views/exploration/ModuleSearchControlV2");
require("../App/views/exploration/EnrolButton");
require("../App/views/exploration/ResultsFilter");
require("../App/views/exploration/ExplorableItemsGroupHeader");
require("../App/views/exploration/ModuleExplorationItemView");
require("../App/views/exploration/ExploreModulesListing");
require("../App/views/exploration/MySkillsSelector");
require("../App/views/exploration/ModulesExplorer");
require("../App/views/exploration/ExploreView");
require("../App/views/exploration/ModuleExplorationDetailedView");
require("../App/views/exploration/ReporteeEnrollmentView");
require("../App/views/exploration/TargetGroupListingView");
require("../App/views/exploration/MySkillsView");
require("../App/views/exploration/AllPersonalizedSkillsView");
require("../App/views/exploration/SkillEnrollView");
require("../App/views/exploration/ProgramWithSkillsView");
require("../App/views/exploration/ModuleSearchResultsView");
require("../App/views/exploration/ModuleSearchResultsViewV2");
require("../App/views/exploration/ModuleTrainerSearchResultsViewV2");
require("../App/views/exploration/overlays/SkillsProficiencySelector"); //overlay component to select skill proficiency
require("../App/views/exploration/nlpsearch/ModulesExplorer.js");
require("../App/views/exploration/nlpsearch/FilterFacets.js");
require("../App/views/exploration/nlpsearch/ExploreModuleListing.js");
require("../App/views/exploration/TrainerSearchResultsView");
require("../App/views/exploration/ClassroomInstructorListView.js");

// Buzz View
require("../App/model/buzz/BuzzPostItem");
require("../App/model/buzz/BuzzPostItemAttachment");
require("../App/model/buzz/BuzzPostComment");
require("../App/model/enum/MediaTypes");
require("../App/views/buzz/BuzzPostAttachmentDisplay");
require("../App/views/buzz/BuzzPostAttachmentView");
require("../App/views/buzz/BuzzPostCreationForm");
require("../App/views/buzz/BuzzSharePreferences");
require("../App/views/buzz/BuzzPostItemDisplay");
require("../App/views/buzz/AudioPlayer");
require("../App/views/buzz/CaptureVideo");
require("../App/views/buzz/TagDisplay");
require("../App/views/buzz/BuzzDetailedView");
require("../App/views/buzz/BuzzCommentItemDisplay");
require("../App/views/buzz/BuzzPostCommentCreationForm");
require("../App/views/buzz/BuzzView");
require("../App/views/buzz/BuzzTypeTabs");
require('../App/views/buzz/CorpBuzzPostListingView');
require('../App/views/buzz/BuzzPostArtifactDisplay');
require('../App/views/buzz/BuzzArtifactShareDisplay');

// SkillDetail View - Can be loaded on demand
require("../App/model/skill/SkillModule.js");
require("../App/model/skill/LiveV2ModuleInfo.js");
require("../App/model/skill/LearnerSkillModule");
require("../App/model/skill/ClassRoomSession");
require("../App/model/skill/ClassRoomModule");
require("../App/model/skill/ModuleBatch");
require("../App/model/skill/DiscoverabilityData");
require("../App/model/skill/BatchInstructor");
require("../App/model/survey/Survey");
require("../App/model/survey/SurveyQuestion");
require("../App/model/skill/ClassRoomParticipant");
require("../App/model/artifact/ArtifactContent");
require("../App/model/mooc/MoocPartner");
require("../App/views/skilldetail/LiveModuleOperationsHelper");
require("../App/views/skilldetail/learner/LearnerSelfPacedModuleItem");
require("../App/views/skilldetail/designer/SelfPacedModuleItem");
require("../App/views/skilldetail/designer/selfpacedmodule/SelfpacedModuleCreationView");
require("../App/views/skilldetail/designer/livemodule/LiveModuleCreationView");
require("../App/views/skilldetail/designer/livemodule/ModuleBasicsScreen");
require("../App/views/skilldetail/designer/livemodule/LearnerLiveModuleActivitiesView");
require("../App/views/skilldetail/designer/livemodule/ModuleDefinitionView");
require("../App/views/skilldetail/designer/livemodule/ModuleInviteScreen");
require("../App/views/skilldetail/designer/selfpacedmodule/SelfpacedModuleContentManager");
require("../App/views/skilldetail/designer/selfpacedmodule/ModuleSurveyManager");
require("../App/views/skilldetail/designer/ModulePriceOverrideComponent");
require("../App/views/skilldetail/designer/LeaderPointsOverrideComponent");

require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/SelfpacedModuleCreationView");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ModuleSettingsView");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/BottomButtonContainer");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ModuleDefinitionCreationView");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ModuleCustomControls");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ModuleDiscoverabilitySettingsView");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ActivitySettings");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/SelfpacedModuleContentFlowView");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/PublishSettings");

// Classroom Module View
require("../App/views/skilldetail/designer/ClassRoomModuleItem");
require("../App/views/skilldetail/designer/ClassRoomDetailedView");
require("../App/views/skilldetail/designer/ClassRoomModuleContentManager");
require("../App/views/skilldetail/designer/ClassRoomModuleTrackingManager");
require("../App/views/skilldetail/designer/ClassroomModuleBatchQRCodeView");
require("../App/views/skilldetail/designer/ClassRoomTrackingDetail");
require("../App/views/skilldetail/designer/ClassRoomModuleSurveyManager");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchesView");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchListingWidget");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchDetailView");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchUsersView");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchSessions");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchSession");
require("../App/views/skilldetail/designer/classroommodule/BatchMoveComponent");
require("../App/views/skilldetail/designer/classroommodule/ModuleBatchProofAttachmentsView");
require("../App/views/skilldetail/designer/classroommodule/ClassroomBatchLocation");
require("../App/views/skilldetail/designer/classroommodule/ClassroomAttendanceListModal");

require("../App/views/survey/SurveyQuestionItem");
require("../App/views/survey/SurveyQuestionsAnalytics");
require("../App/views/survey/SurveyQuestionAnalyticsItem");
require("../App/views/survey/SurveyAnalyticsChart");
require("../App/views/survey/SurveyAuthoringManager");
require("../App/views/survey/SurveyAnsweringWidget");
require("../App/views/skilldetail/learner/LearnerLiveModuleItem");
require("../App/views/skilldetail/designer/NewLiveModuleItem");
require("../App/views/skilldetail/designer/MOOCModuleItem");
require("../App/views/skilldetail/designer/moocmodule/MoocModuleCreationView");
require("../App/views/skilldetail/designer/ModuleCreationHelper.js");
require("../App/views/skilldetail/designer/ModuleEditHelper");
require("../App/views/skilldetail/designer/ModuleTypeSelector.js");
require("../App/views/skilldetail/designer/LiveModuleSettingsConfigurator");
require("../App/views/skilldetail/ModuleRenderHelper.js");
require("../App/views/skilldetail/CorporateTrainerModuleItem.js");
require("../App/views/skilldetail/designer/ClassroomUsersNotifyView")
require("../App/views/skilldetail/ModulesView"); // TODO: This will be changed
require("../App/views/skilldetail/CorpModulesView");
require("../App/views/skilldetail/SkillDetailedView.js");

//micro experience
require("../App/model/microExperience/Ojt");

//Artifact model (Crawled contents)
require("../App/model/artifact/Artifact");

//New Trainer SkilldetailedView
require("../App/views/skilldetail/TrainerSkillDetailView");
require("../App/views/skilldetail/TrainerModuleCreationView");
require("../App/views/skilldetail/designer/SkillUserManagementView");
require("../App/views/skilldetail/designer/widgets/SkillUserListingWidget");
require("../App/views/skilldetail/designer/widgets/SkillUserListItem");
require("../App/views/skilldetail/designer/widgets/SkillUserDetailItem");
require("../App/views/skilldetail/designer/ModuleTypeSelectorV2.js");
require("../App/views/skilldetail/designer/components/ImageSlider.js");
require("../App/views/skilldetail/designer/selfpacedmodule/selfpacedmodulev2/ModuleDefinitionView");

//Trainer new modules
require("../App/views/skilldetail/corp/CorpSelfPacedModuleItem.js");
require("../App/views/skilldetail/corp/CorpLiveModuleItem.js");
require("../App/views/skilldetail/corp/CorpClassRoomModuleItem.js");
require("../App/views/skilldetail/corp/CorpMoocModuleItem.js");
// require("./App/views/skilldetail/corp/SelfPacedDescriptiveView.js");
require("../App/views/skilldetail/corp/SelfPacedActivitySelection");
require("../App/views/skilldetail/corp/SelfPacedActivityCard");
require("../App/views/skilldetail/corp/SelfPacedActivityComboSelection");

//New Trainer View
require("../App/views/skilldetail/designer/ModuleMigrationView");

//New Learner View
require("../App/components/HorizontalScroller");
require("../App/views/corporate/LandingPageBannerView");
require("../App/components/ModalGroupedFilter");
require("../App/views/corporate/ContinueLearningView");
require("../App/views/corporate/CustomModulesView");
require("../App/model/peopleevaluation/EvaluationFeedback");


// Module-Activities View - Can be loaded on demand

require("../App/model/activity/Activity.js");
require("../App/model/activity/LearnerActivity");
require("../App/model/skill/TrainingModuleItem");
require("../App/views/module/designer/ActivityItemDisplay.js");
require("../App/views/module/designer/ActivityCreationHelper.js");

require("../App/views/module/designer/ActivityTypeSelector.js");
require("../App/views/module/designer/EducationActivityPicker.js");
require("../App/views/module/designer/SelfPacedModulePublishing");
require("../App/views/module/designer/ModuleAnalyticsView");
require("../App/views/module/learner/LearnerActivityItemDisplay");
require("../App/views/module/ActivityListingView");
require("../App/views/livev2/DisprzLiveV2");
require("../App/views/replay/ViewExternalLiveReplay");
require("../App/views/livev2/GameinarSession");
require("../App/views/livev2/CLassroomGameinarSession");
require("../App/views/module/ModuleDetailedView.js");
require("../App/views/activity/ActivityViewHelper.js");
require("../App/views/activity/OptionManipulator");
require("../App/views/activity/ActivityDurationManipulator");
require("../App/views/activity/WithActivityDurationState");
require("../App/views/activity/ActivityAssetReuploadHelper.js");
require("../App/views/skilldetail/learner/activityconsumption/ModuleActivitiesListingView");
require("../App/views/skilldetail/learner/activityconsumption/ModuleCompletionPoints");

// Document Activity UI (document + video) - can be loaded on demand
window.IScroll = require("iscroll/build/iscroll-zoom");
require("../App/model/activity/FileProcessResponse");
require("../App/model/activity/ExportProcessResponse");
require("../App/model/activity/ProgressProcessResponse");
require("../App/model/activity/InteractiveAnalyticsModel");
require("../App/model/activity/DocumentActivity");
require("../App/model/activity/PageCollectionModel");
require("../App/model/activity/VideoInteractiveQuestion");
require("../App/model/activity/VideoActivity");
require("../App/model/activity/InteractiveActivity");
require("../App/model/activity/ActivityItemsUsageAnalyticsModel");
require("../App/model/activity/ActivityPlaybackUsageAnalyticsModel");
require("../App/model/activity/ActivityInteractiveUsageAnalyticsModel");
require("../App/model/enum/FileProcessing");
require("../App/model/enum/LeaderboardEvents");
window.ProgressBar = require("progressbar.js"); // http://progressbarjs.readthedocs.org/en/latest/
require("../App/views/activity/document/DocumentSelectionSplashView");
require("../App/views/activity/document/FileUploadProcessor");
require("../App/views/activity/document/DocumentViewer");
require("../App/views/activity/document/DocumentActivityView");
require("../App/views/activity/document/DocumentViewershipLegend");
require("../App/model/activity/learnerAnalytics/DocumentActivityLearnerAnalyticsModel");
require("../App/views/activity/document/DocumentActivityLearnerAnalyticsView");
require("../App/views/activity/document/DocumentActivityAnalyticsView");
require("../App/views/activity/video/PlaybackIndicator");
require("../App/views/activity/video/FlowPlayerViewer");
require("../App/views/activity/video/VideoViewer");
require("../App/views/activity/video/VideoActivityView");
require("../App/model/activity/learnerAnalytics/VideoActivityLearnerAnalyticsModel");
require("../App/model/analytics/InteractiveVideoAnalytics");
require("../App/views/activity/video/VideoActivityLearnerAnalyticsView");
require("../App/views/activity/youtube/YoutubeActivityView");
require("../App/views/activity/weblink/WeblinkSettings");
require("../App/views/activity/weblink/WeblinkActivityView");
require("../App/views/activity/weblink/TGAAnalytics/GameAnalyticsTabs");
require("../App/views/activity/weblink/TGAAnalytics/GameAnalyticsSummaryTab");
require("../App/views/activity/weblink/TGAAnalytics/GameAnalyticsByUDFTab");
require("../App/views/activity/weblink/TGAAnalytics/GameAnalyticsByUsers");
require("../App/views/activity/weblink/TGAAnalytics/GameAnalyticsByQuestions");
require("../App/views/activity/interactive/InteractiveViewer");
require("../App/views/activity/interactive/InteractiveActivityView");
require("../App/views/activity/interactive/interactiveActivityAnalytics/InteractiveActivityAnalyticsTabs");
require("../App/views/activity/interactive/interactiveActivityAnalytics/InteractiveActivityQuestionDrilldownTable");

require("../App/model/attachment/FileAttachment");
require("../App/views/activity/assignment/AssignmentActivityView");
require("../App/views/activity/assignment/AssignmentGradeUserListing");
require("../App/views/activity/assignment/AssignmentGradingForUser");
require("../App/views/activity/assignment/LearnerAssignmentActivityView");
require("../App/views/activity/assignment/AssignmentRubricsView");
require("../App/views/activity/assignment/AssignmentAnalyticsView");
require("../App/views/activity/assignment/AssignmentAnalyticsByUserView");
require("../App/views/activity/assignment/AssignmentUserAnalyticsView");
require("../App/views/activity/assignment/AssignmentQuestionAnalytics");
require("../App/views/attachment/AttachmentView");
require("../App/views/attachment/AttachmentItemDisplay");
require("../App/views/attachment/VisualAttachmentViewer");
require("../App/components/widgets/RichTextEditor");
require("../App/components/widgets/RichTextEditorStyleControlView");
require("../App/model/activity/AssignmentActivity");
require("../App/model/activity/LearnerAssignmentActivity");
require("../App/model/activity/AssignmentQuestion");
require("../App/model/activity/AssignmentQuestionResponse");
require("../App/model/activity/AssignmentRubrics");
require("../App/model/activity/AssignmentUserGrading");
require("../App/views/activity/assignment/AssignmentSettings");
require("../App/views/activity/assignment/AssignmentParticipantListing");

// Quiz UI - Can be loaded on demand
require("../Libraries/compiled/quiz-all.js");
require("../App/model/activity/QuizQuestionDifficultyLevel");
require("../App/model/activity/QuizQuestion.js");
require("../App/model/activity/QuizParticipantAnswerSummary.js");
require("../App/model/activity/QuizParticipantAnalytics.js");
require("../App/model/activity/QuizSettings.js");
require("../App/model/activity/QuizAnalyticsSummary");
require("../App/model/activity/QuizAnalyticsSummaryByUDF");
require("../App/model/activity/QuizSectionSummary");
require("../App/views/activity/quiz/QuizDataHelper.js");
require("../App/views/activity/quiz/translation/QuizTranslationHelper.js");
require("../App/views/activity/quiz/quizquestion/QuizQuestionItem.js");
require("../App/views/activity/quiz/quizquestion/QuizOptionItem.js");
require("../App/views/activity/quiz/quizquestion/DifficultyLevelSelector.js");
require("../App/views/activity/quiz/quizquestion/QuizQuestionValidityMessage.js");
require("../App/views/activity/quiz/quizquestion/QuizQuestionActionButtons.js");
require("../App/views/activity/quiz/quizquestion/ParticipantQuestionNavigator.js");
require("../App/views/activity/quiz/quizquestion/ParticipantQuizOptionItem.js");
require("../App/views/activity/quiz/designer/QuizViewStates.js");
require("../App/views/activity/quiz/designer/QuizCreationSplashView.js");
require("../App/views/activity/quiz/designer/QuizSettingsDisplay.js");
require("../App/views/activity/quiz/designer/QuizQuestionListing.js");
require("../App/views/activity/quiz/designer/QuizQuestionDetailedView.js");
require("../App/views/activity/quiz/designer/QuizView.js");
require("../App/model/activity/QuizQuestionAnswer.js");
require("../App/views/activity/quiz/participant/QuizParticipantViewStates.js");
require("../App/views/activity/quiz/participant/QuizQuestionParticipantView.js");
require("../App/views/activity/quiz/participant/ParticipantAnswerValidityMessage.js");
require("../App/views/activity/quiz/designer/SectionListing.js");
require("../App/views/activity/quiz/designer/QuizSection.js");
require("../App/helpers/JsonHelper.js");
require("../App/helpers/GenAiGenerationHelper/GenAiParserForQuiz.js")

//API helper
require("../App/helpers/ApiHelper/ApiCaller.js")
require("../App/helpers/ApiHelper/EndPoints.js")
require("../App/helpers/ApiHelper/SelfpacedServiceHelper.js")


// window.Highcharts = require("highcharts");
// window.HighchartsMore = require('highcharts-more');
require("../App/views/activity/quiz/ScoreDisplay.js");
require("../App/views/activity/quiz/ScoreBreakupDisplay.js");
require("../App/views/activity/quiz/participant/QuizParticipantScoreReport.js");
require("../App/views/activity/quiz/participant/QuizParticipantBenchMarkReport.js");
require("../App/views/activity/quiz/participant/QuizParticipantRankPosition.js");
require("../App/views/activity/quiz/participant/QuizParticipantRank.js");
require("../App/views/activity/quiz/participant/QuizParticipantView.js");
require("../App/views/activity/quiz/analytics/QuizAnalyticsView");
require("../App/views/activity/quiz/analytics/QuizAnalyticsByQuestions");
require("../App/views/activity/quiz/analytics/QuizAnalyticsByUserAttributes");
require("../App/views/activity/quiz/analytics/CorpQuizAnalyticsByUsersView");
require("../App/views/activity/quiz/analytics/QuizSummaryView");
require("../App/views/activity/quiz/analytics/QuizParticipantCountView");
require("../App/views/activity/quiz/analytics/QuizScoreDistributionView");
require("../App/views/activity/quiz/analytics/QuizActivityBatchScoreDistributionView");
require("../App/views/activity/quiz/analytics/QuizActivityBatchScoreGridView");
require("../App/views/activity/quiz/analytics/QuizActivityBatchAnalyticsView");
require("../App/views/activity/quiz/analytics/QuizActivityBatchParticipantCountView");

// Flash Cards activity
require("../App/model/activity/flashcard/FlashcardActivity");
require("../App/model/activity/flashcard/FlashcardPage");
require("../App/model/activity/flashcard/FlashcardPageMetaData");
require("../App/model/activity/flashcard/FlashcardQuestion");
require("../App/model/activity/flashcard/FlashcardQuestionResponse");
require("../App/model/activity/flashcard/FlashcardPageItem");
require("../App/views/activity/flashcard/FlashcardActivityCreationView");
require("../App/views/activity/flashcard/FlashcardPageOverview");
require("../App/views/activity/flashcard/FlashcardActivityPageView");
require("../App/views/activity/flashcard/FlashcardPageItemView");
require("../App/views/activity/ActivityAnalyticsView");

// Flash Cards activity v2
require("../App/views/activity/flashcardv2/FlashcardAnalyticsView");
require("../App/views/activity/flashcardv2/FlashcardActivityCreationViewV2");
require("../App/views/activity/flashcardv2/FlashcardPageOverviewV2");
require("../App/views/activity/flashcardv2/FlashcardActivityPageViewV2");
require("../App/views/activity/flashcardv2/FlashcardPageItemViewV2");
require("../App/views/activity/flashcardv2/TextToSpeechCreationView");
require("../App/views/activity/flashcardv2/AudioRecorderView");
require("../App/views/activity/flashcardv2/FlashcardImageCropper");
require("../App/views/activity/flashcardv2/FlashcardActivityPreview");
require("../App/views/activity/flashcardv2/FlashcardActivityPreviewDevice");

// Splashscreen : Intermediate screen between Disprz to third party content provider
require("../App/views/splashscreen/SplashScreen");
require("../App/views/splashscreen/SingleBrick");

// Administration Module
require("../App/model/theme/ThemeItem");
require("../App/model/theme/ThemeList");
require("../App/views/admin/dashboard/UserCountsMetric");
require("../App/views/admin/dashboard/UserActivityTrend");
require("../App/views/admin/dashboard/SkillRankingDetails");
require("../App/views/admin/dashboard/DashboardView");
require("../App/views/admin/dashboard/ActiveUserSummaryByRoleView");
require("../App/model/activity/adminanalytics/ModuleCompletionMetricsModel");
require("../App/model/activity/adminanalytics/CompletionFunnelsDrilldownModel");
require("../App/model/activity/adminanalytics/UDFModuleConpletionMetricsModel");
require("../App/model/activity/adminanalytics/SkillLevelCompletionMetricsModel");
require("../App/views/admin/completionRatioAnalytics/CompletionDataExportHelperMixin");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioByUserDefinedFields");
require("../App/views/admin/completionRatioAnalytics/UdfPreferenceSelectorPopup");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioByUser");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioByPrograms");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioByModules");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioAnalytics");
require("../App/views/admin/completionRatioAnalytics/CompletionRatioAndLevelDetailsView");
require("../App/views/admin/completionRatioAnalytics/CompletionFunnels");
require("../App/views/admin/leaderboardpointsreport/LeaderboardPointsReport");
require("../App/views/admin/leaderboardpointsreport/LeaderboardPointsReportByLearner");
require("../App/views/admin/leaderboardpointsreport/LeaderboardPointsReportByType");
require("../App/views/admin/avReport/AvReport");
require("../App/views/admin/reportview/reportview");
require("../App/views/admin/certificatesView/CertificatesView");
require("../App/views/admin/certificatesView/CertificateDesignBuilder");
require("../App/views/admin/reportAnalytics/TimeSpentReportAnalyticsContainer");
require("../App/views/admin/reportAnalytics/TimeSpentReportAnalyticsViewer");
require("../App/views/admin/notificationHub/NotificationsView");
require("../App/views/admin/paymentAlert/PaymentAlert");

//Learning Wallet
require("../App/views/admin/learningWallet/ExternalPageView");

//Education Certificate views
require("../App/views/admin/certificatesView/EducationCertificatesView/EducationCertificatesView");
require("../App/views/admin/certificatesView/EducationCertificatesView/CourseCertificatesView");

//Corporate Certificate Views
require("../App/model/certificate/UserCertificate");
require("../App/views/corporate/certificates/LearnerCertificatesView");
require("../App/views/corporate/certificates/AdminCertificateAnalytics");
require("../App/views/corporate/certificates/AddCertificateForm");
require("../App/views/corporate/certificates/CertificateActionTypes");
require("../App/views/corporate/certificates/CertificateActions");
require("../App/views/corporate/certificates/CertificateReducer");

//Content generation tool
require("../App/views/contentGeneration/redux/ContentGenerationActionTypes");
require("../App/views/contentGeneration/redux/ContentGenerationActions");
require("../App/views/contentGeneration/redux/ContentGenerationReducer");

require("../App/views/admin/feedbackModule/FeedbackTabs");
require("../App/views/admin/feedbackModule/FeedbackSummary");
require("../App/views/admin/feedbackModule/FeedbackCourse");
require("../App/views/admin/feedbackModule/FeedbackTeacher");
require("../App/views/admin/feedbackModule/drilldown/DrilldownCourse");
require("../App/views/admin/feedbackModule/drilldown/DrilldownTeacher");
require("../App/views/admin/dashboard/KnobWidget");
require("../App/views/admin/dashboard/UsageStatisticsView");
require("../App/views/admin/dashboard/CategorisedLoginCounts");
require("../App/views/admin/dashboard/UsageSummary");
require("../App/views/admin/dashboard/UsageDetailedSummary");
require("../App/views/admin/dashboard/ReportPeriodSelector");

window.Detect = require("../Libraries/Detect/detect.min");
window.livedetect = require("../Libraries/LiveClassDetect/detect.min");
require("../App/views/admin/users/UserAdminTasksKiosk");
require("../App/views/admin/users/UserManipulationScreen");
require("../App/views/admin/users/UserPasswordChangeView");
require("../App/views/admin/users/UserNameChangeView");
require("../App/views/admin/users/ProfileDocDisplay");
require("../App/views/admin/users/UserPermissionSelection");
require("../App/views/admin/users/StudentParentSelection");
require("../App/views/admin/users/UserAdministration");
require("../App/views/admin/users/UserReporteeSelection");
require("../App/model/skill/AdministratorSkillModule");
require("../App/views/admin/livemonitor/AdminLiveModuleItem");
require("../App/views/admin/livemonitor/LiveMonitorView");
require("../App/views/admin/trainingmodulecalendar/TrainingModuleCalendarListItem");
require("../App/views/admin/trainingmodulecalendar/TrainingCalendarListView");
require("../App/views/admin/trainingmodulecalendar/TrainingModuleCalendarView");
require("../App/views/admin/AdministrationView");
require("../App/model/admin/TerminologyItem");
require("../App/views/admin/terminology/TerminologyMasterView");
require("../App/views/admin/leaderboardsettings/LeaderBoardSettings");
require("../App/views/admin/bannerDetails/BannerManagement");
require("../App/views/admin/bannerDetails/BannerItemDisplay");
require("../App/views/admin/bannerDetails/AddNewBanner");
require("../App/model/admin/EmailTypePreference");
require("../App/views/admin/email/EmailSettingsView");
require("../App/views/admin/email/EmailTypeSettingsForm");
require("../App/views/admin/email/EmailCustomizationForm");
require("../App/views/admin/email/EmailFooterSettingsView");
require("../App/views/admin/email/EmailTypePreferenceItem");
require("../App/views/admin/email/EmailTemplatePreview");
require("../App/model/admin/AppLevelRolesAndPermissions");
require("../App/model/admin/ContentEngagementAnalyticsDrilldownModel");
require("../App/views/admin/applevelroles/AppLevelRolesView");
require("../App/views/admin/applevelroles/AppLevelRoleManipulationScreen");
require("../App/views/admin/applevelroles/RolePermissionsItem");
require("../App/model/admin/UserDefinedField");
require("../App/model/admin/UserDefinedFieldListItem");
require("../App/views/admin/userdefinedfields/UserDefinedFieldsView");
require("../App/views/admin/userdefinedfields/LeaderBoardMetadataOptionManipulator");
require("../App/views/admin/userdefinedfields/ListBuilder");
require("../App/views/admin/userdefinedfields/UserDefinedFieldCreation");
require("../App/model/admin/UserDefinedFieldsSkillsMappingEntity");
require("../App/views/admin/udfskillmappings/UDFSkillsMappingManipulationScreen");
require("../App/views/admin/udfskillmappings/UserDefinedFieldsAndSkillsMappingView");
require("../App/views/admin/udfskillmappings/UserDefinedFieldsAndSkillsMappingViewV2");
require("../App/views/admin/performancevspotentialchart/PerformanceVsPotential");
require("../App/views/admin/userdevices/UserDeviceManagement");
require("../App/views/admin/usersearchfilterconfiguration/UserSearchFilterConfiguration");
require("../App/views/admin/proficiencyScaleConfiguration/ProficiencyScaleConfiguration");
require("../App/views/admin/userdevices/UserDeviceRow");
require("../App/views/admin/liveclassdashboard/LiveClassesDashboardView");
require("../App/views/admin/liveclassdashboard/LiveClassFilters");
require("../App/views/admin/liveclassdashboard/LiveClassDetail");
require("../App/views/admin/liveclassdashboard/LiveUserSearch");
require("../App/views/admin/applicationsettings/ApplicationSettingsView");
require("../App/views/admin/users/ProctoredDashboardItem");
require("../App/views/admin/users/ProctoredDashboard");

//K12 Segment - Courses and lessons related

require("../App/views/gradebook/GradebookListing");
require("../App/views/gradebook/GradebookCreationView");
require("../App/views/gradebook/StudentSelectionView");
require("../App/views/gradebook/GradebookComponentListingView");
require("../App/views/gradebook/GradebookScoreView");
require("../App/views/gradebook/GradebookComponentDefinition");
require("../App/views/gradebook/GradebookPublishView");
require("../App/views/gradebook/StudentScoreDrilldown");
require("../App/views/gradebook/ComponentScoreDrilldown");
require("../App/views/gradebook/StudentGradebookCertificate");

// Used in Corporate also
require("../App/views/k12/ActivityCompletionProgressBar");
require("../App/views/k12/HomeActivityCompletionProgressBar");

//k12 - Online education workflow Session Analytics
require("../App/views/k12/sessionanalyticsreport/AttendanceReport");
require("../App/views/k12/sessionanalyticsreport/PercentageAndTiming");
require("../App/components/widgets/RatingStars");
require("../App/components/widgets/FilterFacet");
require("../App/views/notifications/NotificationEntity");
require("../App/views/notifications/NotificationView");


//gradeBook
require("../App/model/gradebook/GradeBook");
require("../App/model/gradebook/GradebookComponent");
require("../App/model/gradebook/CustomGradebookComponentInfo");
require("../App/model/gradebook/StudentGradebookRecord");
require("../App/model/gradebook/StudentGradebookComponentScore");
require("../App/views/leaderboard/LeaderboardView");
require("../App/views/leaderboard/LeaderboardLogsView");
require("../App/views/leaderboard/LeaderboardViewForDashboard");

// Teams
require("../App/views/teams/TeamsView");
require("../App/views/teams/OrganizationTeamsView");
require("../App/views/teams/OverallCompletionReport");
require("../App/views/teams/ReporteeHeaderRow");
require("../App/views/teams/ReportByJourney");


//JourneyView
require('../App/model/Journey/Journey');
require('../App/model/Journey/ManagerJourney');
require('../App/model/Journey/JourneyModule');
require('../App/model/Journey/CorpJourneyModule');
require('../App/model/Journey/JourneySkill');
require("../App/views/journey/JourneyView");
require('../App/views/Journey/DraggableThumbnail');
require('../App/views/Journey/MonthView');
require('../App/views/Journey/MonthView');
require('../App/views/Journey/JourneyListingView');
require('../App/views/Journey/JourneyListingViewForManager');
require('../App/views/Journey/ClassroomModulePlanner');
require('../App/views/Journey/JourneyModulePreview');
require('../App/views/Journey/LearnerJourneyContainer');
require('../App/views/journey/SkillMasterJourneyView');
require('../App/views/journey/CorpJourneySequencer');
require('../App/views/journey/CorpJourneyScoreCard');
require('../App/views/journey/CorpJourneyModulesView');
require('../App/views/journey/JourneyItem');
require('../App/views/journey/JourneyAudiences');
require('../App/views/journey/JourneyAnalyticsView');
require('../App/views/journey/JourneyAnalyticsByModule');
require('../App/views/journey/JourneyAnalyticsByUser');
require('../App/views/journey/JourneyAnalyticsByUserModule');
require('../App/views/journey/IDAPJourneys/IDAPCreationView');
require('../App/views/journey/IDAPJourneys/IdapActivitiesAddtionView');
require('../App/views/journey/IDAPJourneys/IDAPActivityRow');
require('../App/views/journey/IDAPJourneys/EducationActivityItemRow');
require('../App/views/journey/IDAPJourneys/IDAPSurvey');
require('../App/views/journey/IDAPJourneys/IDAPActivityConversationView');
require('../App/model/Journey/IDAPJourney');
require('../App/model/Journey/IDAPJourneyActivity');
require("../App/views/journey/JourneyModuleListingView");
require('../App/views/journey/CorpJourneyExploreMoreSkillsView');
require('../App/views/journey/CorpDevelopmentJourneySkillDetailedView');


//teamSummary
require("../App/views/learningteam/LearningTeamListingView");
require("../App/views/learningteam/LearningTeamView");
require("../App/model/learningteam/LearningTeam");
require("../App/views/learningteam/TeamUserListingWidget");
require("../App/views/learningteam/CorpLearningTeamListingView");
require("../App/views/learningteam/CorpLearningTeamView");
require("../App/views/learningteam/CorpLearningTeamsList");
require("../App/views/learningteam/CorpTeamSocialLearning");


//Organizational Analytics
require("../App/views/organizationalanalytics/OrgReportDashboard");
require("../App/views/organizationalanalytics/OrganizationAnalyticsView");
require("../App/views/organizationalanalytics/ReportChart");
require("../App/views/organizationalanalytics/SkillLevelDrilldown");
require("../App/views/organizationalanalytics/JourneyLevelDrilldown");
require("../App/views/organizationalanalytics/ClassroomModuleLevelDrilldown");
require("../App/views/organizationalanalytics/SelfPacedModuleLevelDrilldown");
require("../App/views/organizationalanalytics/UDFLevelDrilldown");
require("../App/views/organizationalanalytics/ModuleLevelDrilldown");
require("../App/views/organizationalanalytics/AssessmentLevelDrilldown");
require("../App/views/organizationalanalytics/IndentedReportTables");


// New corporate learner landing page
require("../App/views/corporate/CorporateLandingPageView");
require("../App/views/corporate/creatorEconomy/CreatorEconomyBaseComponent");
require("../App/views/corporate/creatorEconomy/CreatorEconomyLandingPageWidget");
require("../App/views/corporate/creatorEconomy/CreatorEconomyFullScreenView");
require("../App/views/corporate/learnerLandingPageLeftPane/LearnerLandingLeftMenu");

require("../App/views/corporate/learnerDashboard/LearnerDashboardView");
require("../App/views/corporate/learnerDashboard/DashboardQuickActions");
require("../App/views/corporate/learnerDashboard/DashboardLearningSections");
require("../App/views/corporate/learnerDashboard/DashboardBannnerView");
require("../App/views/corporate/developmentjourney/StandardJourneyElementCard");
require("../App/views/corporate/developmentjourney/PendingJourneyView");
require("../App/views/corporate/developmentjourney/JourneyItemProgressViewForDashbaord");
require("../App/views/corporate/developmentjourney/JourneyItemProgressView");
require("../App/views/corporate/developmentjourney/JourneyElementsLinks");
require("../App/model/enum/LeaderboardTypes");


//New corporate trainer landing page
require("../App/views/corporate/trainerviews/TrainerProgramsView");
require("../App/views/corporate/trainerviews/TrainerSkillsView");
require("../App/views/corporate/trainerviews/TrainerSkillsViewV2");
require('../App/views/corporate/contentCollection/ContentCollectionTrainerView');
require('../App/views/corporate/contentCollection/ContentCollectionWidget');

// SkillDetailsPageNew
require('../App/views/corporate/skillpage/ModuleFiltersRendererMixin');
require('../App/views/corporate/skillpage/SkillDetailsPageView');
require('../App/views/corporate/skillpage/PersonalizedSkillDetailsPageView');
require('../App/views/corporate/skillpage/ExploreViewSkillDetails');
require('../App/views/corporate/skillpage/ListingViewSkillDetails');
require('../App/views/corporate/skillpage/ListingViewPersonalizedSkillDetails');
require('../App/views/corporate/skillpage/ModuleListItem');


/*New LandingPageFiles*/
require("../App/model/news/NewsBucket");
require("../App/model/news/NewsPost");
require("../App/views/corporate/MyJourneyView");
require("../App/views/corporate/TrendingView");
require("../App/views/corporate/LearningPartnersView");
require("../App/views/corporate/CourseCollectionsView");
require("../App/views/corporate/PendingEvaluationsWidget");
require("../App/views/corporate/LearnerSearchWidget");
require("../App/views/corporate/LearnerAnalyticsView");
require("../App/components/widgets/WidgetContainer");
require('../App/views/corporate/adoption/AdoptionLogger');
require('../App/views/corporate/skills/CategorizedSkillsListingView');
require('../App/views/corporate/skills/PersonalizedSkillsListingView');
require('../App/views/corporate/skills/PersonalizedSkillItem');
require('../App/views/corporate/skills/PersonalizedSkillWidgetV2');
require('../App/views/corporate/skills/PersonalizedSkillsView');
require('../App/views/corporate/skills/SkillAssessment');
require('../App/views/corporate/skills/CompletionMetricsProgressBar');
require('../App/views/corporate/skills/AssessmentRedirectRoute');
require('../App/views/corporate/skills/CategorizedSkillItem');
require('../App/views/corporate/buzz/MyBuzzPostItem');
require('../App/views/corporate/buzz/CorpBuzzPostItem');
require('../App/views/corporate/buzz/MyBuzzPostsListingView');
require('../App/views/corporate/buzz/CreateBuzzPostView');
require('../App/views/corporate/news/NewsBucketItem');
require('../App/views/corporate/news/NewsPostItem');
require("../App/components/widgets/AppTag");
require("../App/views/corporate/developmentjourney/CorpDevelopmentShowAllJourneyItem");
require("../App/views/corporate/developmentjourney/LearnerJourneysWidgetView");
require("../App/views/corporate/LearningRecommendationsView");
require("../App/views/corporate/LearnerRecommendationFullScreenView");
require("../App/views/corporate/MyReporteesWidget");
require("../App/views/corporate/MyReporteeItemView");
require("../App/views/corporate/pendingCourses/PendingCoursesView");
require("../App/views/corporate/pendingCourses/PendingCourseItem");
require("../App/views/corporate/learnerCourses/LearnerCoursesView");
require("../App/views/corporate/learnerLearningWallet/LearningWalletDashboard");
require("../App/views/corporate/learnerLearningWallet/LearningWalletMonthlyRecords");
require("../App/views/corporate/learnerLearningWallet/LearningWalletMonthRecord");

require("../App/model/enum/CorporateWidgetIdentifiers");

//New Learner UI
require("../App/views/corporate/developmentjourney/CorpDevelopmentJourneyItem");
require("../App/views/corporate/developmentjourney/CorpDevelopmentJourneyModuleItem");
require("../App/views/corporate/developmentjourney/JourneyLandingPageView");
require("../App/views/corporate/developmentjourney/CorpDevelopmentAdaptiveJourneyModuleItem");
require("../App/views/corporate/developmentjourney/JourneyModuleCard");
require("../App/views/corporate/developmentjourney/JourneyEvaluationCard");
require('../App/views/corporate/developmentjourney/JourneyCompletionPointsModal');

//New Trainer Flow
require("../App/views/corporate/developmentjourney/AdaptiveJourneyConfigureView");
require("../App/views/corporate/developmentjourney/CorpDevelopmentJourneyCreationSplashView");
require("../App/views/corporate/developmentjourney/AdaptiveJourneyPlanView");
require("../App/views/corporate/developmentjourney/AdaptiveJourneySkillScoreView")

// Lastly the core App-flow related classes/views
require("../App/model/user/LeaderboardLog.js");
require("../App/model/LearningWallet/LearningWalletConfiguration");
require("../App/model/peopleevaluation/PeopleEvaluationConfiguration");
require("../App/views/SAMLRequestHandlerView");
require("../App/views/IDPInitiatedHandlerView");
require("../App/views/LanguageSelectionView");
require("../App/views/RegistrationView");
require("../App/views/EntityContextTagView");
require("../App/views/ModalScreenDisplay");
require("../App/views/UserProfileView");
require("../App/views/StudentLearningAnalyticsView");
require("../App/views/StudentLiveAnalyticsView");
require("../App/views/StudentHomeActivityAnalyticsView");
require("../App/views/TrainingCalendarView");
require("../App/views/ReportHubView");
require("../App/model/analytics/SimpleUsageSummary");
require("../App/model/analytics/AttendenceReportAnalytics");
require("../App/views/MobileCorpLandingPageView");
require("../App/views/CorpLandingPageView");
require("../App/views/UnauthorizedResourceAccessView");
require("../App/views/NoLicenseAssignedView");


require("../App/views/admin/userdefinedfields/UserDefinedFieldHelper");
require("../App/helpers/AppImportHelper");
require("../App/helpers/LogHelper");
require("../App/components/LiveClassIFrame");
require("../App/helpers/GMeetSessionHelper");

// ES6 Components
require("../App/components/AutoTranslateModal");
require("../App/components/CorporateUserConfirmationAlertV2");
require("../App/components/SearchForm");
require("../App/helpers/RichTextHelper");
require("../App/helpers/CalendarHelper");
require("../App/helpers/ActivityHelper");
require("../App/views/users/UserReporteesView");
require("../App/components/CollapsibleText");
require("../App/views/corporate/SearchBarForWidget");

//versioning components
require("../App/views/versioning/components/DetailViewDropdown.js");

// Approval workflow
require("../App/views/corporate/approvalWorkflow/ApprovalWorkflowEntityMapping")
require("../App/views/corporate/approvalWorkflow/ApprovalWorkflowExternalPageView")
require("../App/views/corporate/approvalWorkflow/ApprovalWorkflowLearnerWidget")

//Versioning
require("../App/views/versioning/components/ModuleVersionDropdown");
require("../App/views/versioning/components/VersionNumberTag");
require("../App/views/versioning/helper/VersioningHelper");
require("../App/views/versioning/trainerView/AddLearnerToNewVersionView");
require("../App/views/versioning/trainerView/ModuleVersionCreationView");
require("../App/views/versioning/trainerView/ModuleVersionDeletionView");
require("../App/views/versioning/trainerView/VersioningModalView");
require("../App/views/versioning/trainerView/VersioningSettings");
require("../App/views/versioning/enum/VersionAutomationId.js");
require("../App/views/versioning/enum/VersionFilterTypes.js");

// Froala Editor
window.FroalaEditor = require("react-froala-wysiwyg").default;

// Load Flashcard fonts
require("../App/views/activity/flashcardv2/CustomFontsLoader");


require("../App/views/onboarding/GrowthUserOnboarding");
require("../App/views/onboarding/EssentialsUserOnboarding");
require('../App/views/corporate/skills/AssessmentPopupRedirectView');
require('../App/views/corporate/careerAdvancement/CareerAdvancement');

require('../App/views/corporate/microExperience/OjtMenteeCompletedModal');

require('../App/errors/baseErrorCode');

// searchv2 components
require("../App/views/searchV2/SearchBarV2");
require("../App/views/searchV2/SearchWidgetV2");
require("../App/views/searchV2/TrainerSearchWidgetV2");
require("../App/views/searchV2/LearningContentCardV2");

// E-signature Components
require("../App/views/eSign/TrainerView/EsignSetting.js")


require("../App/views/corporate/LearnerLandingV2/QuickActionView.js");

require("../App/components/TooltipOnDisabledWrapper.js");

console.log("post-login-modules.js load completed");
