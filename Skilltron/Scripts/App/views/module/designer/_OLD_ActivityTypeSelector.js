Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ActivityTypeSelector = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onSelect: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onSelect: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    render: function () {
        var activityTypesConfig = this.getActivityTypesConfiguration(), activityTypes = [];
        activityTypesConfig.forEach(function (a, i) {
            var itemCls = "list-item {0}".format(a.ctrCls);
            if (a.enabled === false) {
                itemCls += " not-clickable list-item-disabled";
            }
            activityTypes.push(
                <li className={itemCls} key={i} onClick={this.onActivityTypeSelection}
                    data-activitytype={a.activityType}>
                    <AppIcon ctrCls="activity-type-icon" iconCls={a.iconCls} />
                    <div className="activity-type-description">{a.descriptionText}</div>
                </li>);
        }, this);

        return (
            <div className={this.props.ctrCls || "row v-span-viewport-below-top-bar"}>
                <div className="col-xs-12 col-md-offset-1 col-md-10 activity-type-selector">
                    <div>I want to add...</div>
                    <ul>
                        {activityTypes}
                    </ul>
                    <div className="button-container text-center">
                        <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.onCancel}/>
                    </div>
                </div>
            </div>
        );
    },

    onActivityTypeSelection: function (e) {
        var activityType = parseInt(e.currentTarget.getAttribute("data-activitytype"));
        this.props.onSelect(activityType);
    },

    getActivityTypesConfiguration: function () {
        return [
            {
                activityType: Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD,
                iconCls: "icon-white-paper",
                ctrCls: "document-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.docActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.READING_MATERIALS
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.VIDEO,
                iconCls: "icon-play-video",
                ctrCls: "video-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.videoActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.RICH_MEDIA
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO,
                iconCls: "icon-youtube",
                ctrCls: "youtube-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.youtubeActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.RICH_MEDIA
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.WEBLINK,
                iconCls: "icon-weblink",
                ctrCls: "weblink-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.weblinkActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.READING_MATERIALS
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.QUIZ,
                iconCls: "icon-quiz",
                ctrCls: "quiz-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.quizActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.ASSESSMENTS
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.INTERACTIVE,
                iconCls: "icon-interactivefile",
                ctrCls: "interactive-activity",
                descriptionText: S.getLocaleText("moduleDetailedView.activityTypeSelection.interactiveActivityDescription"),
                enabled: true,
                category: this.CategoryTypes.RICH_MEDIA
            },
            {
                activityType: Skilltron.model.Activity.ActivityTypes.ASSIGNMENT,
                iconCls: "icon-assignment",
                ctrCls: "assignment-activity",
                descriptionText: "AN ASSIGNMENT with a question that will engage your participants at a qualitative level and help collect responses, which you can later assess manually.",
                enabled: true,
                category: this.CategoryTypes.ASSESSMENTS
            }
        ];
    },

    CategoryTypes: {
        READING_MATERIALS: 1,
        RICH_MEDIA: 2,
        ASSESSMENTS: 3
    }

});
