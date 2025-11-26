Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ActivityTypeSelector = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onSelect: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        activitiesForLiveClass:React.PropTypes.bool,
        onActivityCloned: React.PropTypes.func,
        onImport: React.PropTypes.func,
        toAllowImportActivities: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            activitiesForLiveClass:false,
            onSelect: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onActivityCloned: Utils.emptyFn,
            onImport: Utils.emptyFn,
            toAllowImportActivities: false
        };
    },

    getInitialState: function () {
        return {
            viewState: 1 // 1 = activity selector , 2 = activity importer
        }
    },

    render: function () {
        if (this.state.viewState === 1) {
            return this.renderActivitySelector();
        } else {
            return (
                <SkilltronUI.view.module.EducationActivityPicker
                    ctrCls={this.props.ctrCls}
                    onSelect={this.props.onSelect}
                    onCancel={this.props.onCancel}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onActivityCloned={this.props.onActivityCloned}
                    onBackToSelector={this.switchToTypeSelectionMode}
                />
            );
        }
    },


    renderActivitySelector: function () {
        var activityTypesConfig = this.getActivityTypesConfiguration(), categoryTypes = [];
        var categoryTypesConfig = activityTypesConfig.groupBy(function (item) {
            return item.category;
        });

        categoryTypesConfig.forEach(function (category, index) {
            var categoryDisplayConfig = this.CategoryTypeDefinitions[category.key];
            categoryTypes.push(
                <div className={"category-ctr text-uppercase " + categoryDisplayConfig.ctrCls} key={index}>
                    <div className="category-details">
                        <AppIcon iconCls={categoryDisplayConfig.iconCls}/>
                        <div className="category-name">{categoryDisplayConfig.name}</div>
                    </div>
                    <ul>
                        {this.setCategorisedActivityTypeConfigurations(category.values)}
                    </ul>
                </div>
            );
        }, this);

        var importActivity = "", corporateImport = "";
        if (this.props.user.isK12Segment()) {
            importActivity = (
                <AppButton
                    buttonLabel={"lessonPlanningView.lessonDetails.activityTypeSelector.cloneActivityButtonLabel"}
                    buttonCls="action"
                    buttonIconCls="icon-run-in-bg"
                    clickHandler={this.switchToImportMode}/>
            );
        }
        if (this.props.toAllowImportActivities) {
            corporateImport = <div className="button-container text-center">
                                <AppButton buttonLabel="skillDetailedView.creation.importActivitiesBtnLabel"
                                           buttonCls="add-activity-btn"
                                           clickHandler={this.props.onImport}/>
                            </div>;
        }
        return (
            <div className={this.props.ctrCls || "row v-span-viewport-below-top-bar"}>
                <div className="col-xs-12 col-md-offset-1 col-md-10 activity-type-selector">
                    <div className="add-activity text-uppercase">
                        {S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.addActivityLabel")}
                    </div>
                    <div className="category-types">
                        {categoryTypes}
                        {corporateImport}
                    </div>
                    <div className="cancel-button-ctr text-center">
                        <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.onCancel}/>
                        {importActivity}
                    </div>
                </div>
            </div>
        );
    },

    setCategorisedActivityTypeConfigurations: function (category) {
        var activityTypes = [];
        category.forEach(function (activity, index) {
            var itemCls = "list-item {0}".format(activity.ctrCls);
            if (activity.enabled === false) {
                itemCls += " not-clickable list-item-disabled";
            }
            activityTypes.push(
                <li className={itemCls} key={index} onClick={this.onActivityTypeSelection}
                    data-activitytype={activity.activityType} data-activitycategory={activity.category}>
                    <AppIcon ctrCls="activity-type-icon" iconCls={activity.iconCls}/>
                    <div className="activity-type-description">{activity.descriptionText}</div>
                </li>
            )
        }, this);
        return activityTypes;
    },

    onActivityTypeSelection: function (e) {
        var activityType = parseInt(e.currentTarget.getAttribute("data-activitytype"));
        this.props.onSelect(activityType);
    },

    switchToImportMode: function () {
        this.setState({viewState: 2});
    },

    switchToTypeSelectionMode: function () {
        this.setState({viewState: 1});
    },

    getActivityTypesConfiguration: function () {
        if(this.props.activitiesForLiveClass){
            return [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.WEBLINK,
                    iconCls: "icon-weblink",
                    ctrCls: "weblink-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameWebLinks"),
                    enabled: true,
                    category: this.CategoryTypes.READING_MATERIALS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz",
                    ctrCls: "quiz-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameObjectiveTypeQuiz"),
                    enabled: true,
                    category: this.CategoryTypes.ASSESSMENTS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
                    iconCls: "icon-interactivefile",
                    ctrCls: "interactive-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameInteractiveGamesSimulations"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.ASSIGNMENT,
                    iconCls: "icon-assignment",
                    ctrCls: "assignment-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameOpenEndedSubjective"),
                    enabled: true,
                    category: this.CategoryTypes.ASSESSMENTS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.FLASHCARD,
                    iconCls: "icon-flashcards",
                    ctrCls: "assignment-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                }
            ];
        }
        else{
            return [
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD,
                    iconCls: "icon-white-paper",
                    ctrCls: "document-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameDocumentSlides"),
                    enabled: true,
                    category: this.CategoryTypes.READING_MATERIALS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                    iconCls: "icon-video",
                    ctrCls: "video-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameVideos"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
                    iconCls: "icon-youtube",
                    ctrCls: "youtube-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameYoutubeVideos"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.WEBLINK,
                    iconCls: "icon-weblink",
                    ctrCls: "weblink-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameWebLinks"),
                    enabled: true,
                    category: this.CategoryTypes.READING_MATERIALS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                    iconCls: "icon-quiz",
                    ctrCls: "quiz-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameObjectiveTypeQuiz"),
                    enabled: true,
                    category: this.CategoryTypes.ASSESSMENTS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
                    iconCls: "icon-interactivefile",
                    ctrCls: "interactive-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameInteractiveGamesSimulations"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.ASSIGNMENT,
                    iconCls: "icon-assignment",
                    ctrCls: "assignment-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameOpenEndedSubjective"),
                    enabled: true,
                    category: this.CategoryTypes.ASSESSMENTS
                },
                {
                    activityType: Skilltron.model.Activity.ActivityTypes.FLASHCARD,
                    iconCls: "icon-flashcards",
                    ctrCls: "assignment-activity",
                    descriptionText: S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryNameFlashCards"),
                    enabled: true,
                    category: this.CategoryTypes.RICH_MEDIA
                }
            ];
        }
    },

    CategoryTypes: {
        READING_MATERIALS: 1,
        RICH_MEDIA: 2,
        ASSESSMENTS: 3
    },

    CategoryTypeDefinitions: {
        1: {
            get name() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.ReadingMaterials") },
            iconCls: "icon-lessons",
            ctrCls: "reading-materials-category"
        },
        2: {
            get name() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.RichMedia") },
            iconCls: "icon-richmedia-contents",
            ctrCls: "rich-media-content-category"
        },
        3: {
            get name() { return S.getLocaleText("lessonPlanningView.lessonDetails.activityTypeSelector.categoryTypeDefinitions.Assessments") },
            iconCls: "icon-assessment",
            ctrCls: "assessments-category"
        }
    }

});
