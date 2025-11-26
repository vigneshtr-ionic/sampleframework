Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.GradebookCreationView = React.createClass({
    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        onCreate: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        programData: React.PropTypes.object,
        courseData: React.PropTypes.object,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        gradebook: React.PropTypes.object,
        lessonCollection: React.PropTypes.array,
        onGradebookSaved: React.PropTypes.func,
        isPublishMode: React.PropTypes.bool,
        onPublish: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            lessonCollection: [],
            onGradebookSaved: Utils.emptyFn,
            isPublishMode: false,
            onPublish: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1-5 steps
            batchCollection: []
        };
    },

    componentDidMount: function () {
        if (!this.props.gradebook.isNew()) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("gradebookView.retrievingGradeBookLabel")
            });
            var me = this;
            var getGradebookOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/getGradebookDetails/{0}"
                    .format(this.props.gradebook.gradebookId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var gradebookData = JSON.parse(responseText);
                    me.props.gradebook.initComponents(gradebookData.componentListing);
                    me.props.gradebook.updateBatches(gradebookData.batches);
                    me.setState({}, function () {
                        if (me.props.isPublishMode) {
                            me.setState({
                                viewState: 4
                            });
                        }
                    });
                }
            });

            getGradebookOperation.submitRequest();
        }

        var me = this;
        var getBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/getBatches"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var batchCollection = JSON.parse(responseText);

                me.setState({
                    batchCollection: batchCollection
                });
            }
        });
        getBatchesOperation.submitRequest();
    },

    render: function () {
        var pageTitle = "";
        if (this.props.gradebook.isNew()) {
            pageTitle = S.getLocaleText("gradebookView.newGradeBookUnderCourseTitle").format(this.props.courseData.name);
        } else {
            pageTitle = S.getLocaleText("gradebookView.gradeBookNameUnderCourseTitle").format(this.props.gradebook.name, this.props.courseData.name)
        }
        return (
            <div className="grade-book-create-view position-relative v-span-viewport-below-top-bar gr-full-width">
                <div className="new-grade-title">
                    {pageTitle}
                    <AppButton
                        clickHandler={this.props.onCancel}
                        buttonCls="cancel-button secondary-button"
                        buttonIconCls="icon-close-delete"/>
                </div>
                {this.renderTopNavigator()}
                {this.renderCurrentStep()}
                <AppButton
                    buttonCls={"tab-step-buttons previous-step"}
                    clickHandler={this.moveUserToNextStep}
                    buttonData={this.state.viewState - 1}
                    disabled={(this.state.viewState === 1)}
                    buttonIconCls="icon-previous"/>
                <AppButton
                    buttonCls={"tab-step-buttons next-step"}
                    buttonData={this.state.viewState + 1}
                    disabled={!this.isAllowedToMoveNext()}
                    clickHandler={this.moveUserToNextStep}
                    buttonIconCls="icon-next"/>
            </div>
        );
    },

    renderCurrentStep: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                var me = this;
                toRender = (
                    <SkilltronUI.view.gradebook.StudentSelectionView
                        gradebook={this.props.gradebook}
                        batchCollection={this.state.batchCollection}
                        courseId={this.props.courseId}
                        onGradebookParameterChange={this.updateGradebook}
                        onSaveGradebook={function () {
                            if (me.props.gradebook.isNew()) {
                                me.props.onGradebookSaved();
                            }
                            me.onTabSelection(2)
                        }}
                    />
                );
                break;
            case 2:
                toRender = (
                    <SkilltronUI.view.gradebook.GradebookComponentListingView
                        gradebook={this.props.gradebook}
                        lessonCollection={this.props.lessonCollection}
                        onGradebookParameterChange={this.updateGradebook}
                        userContext={this.props.userContext}
                        user={this.props.user}
                        programData={this.props.programData}
                        courseData={this.props.courseData}
                    />
                );

                break;
            case 3:// fill score screen
                toRender = (
                    <SkilltronUI.view.gradebook.GradebookScoreView
                        user={this.props.user}
                        courseData={this.props.courseData}
                        gradebook={this.props.gradebook}/>
                );
                break;
            case 4:
                toRender = (
                    <SkilltronUI.view.gradebook.GradebookScoreView
                        user={this.props.user}
                        isPublishMode={this.props.isPublishMode}
                        onPublish={this.props.onPublish}
                        courseData={this.props.courseData}
                        gradebook={this.props.gradebook}
                        viewState={2}
                    />
                );
                break;
            case 5:
                toRender = (
                    <SkilltronUI.view.gradebook.GradebookScoreView
                        user={this.props.user}
                        courseData={this.props.courseData}
                        gradebook={this.props.gradebook}
                        viewState={3}
                    />
                );
                break;
            default:
                toRender = (
                    <div className="search-widget"/>
                );

        }
        return toRender;
    },

    updateGradebook: function () {
        this.setState({});
    },

    moveUserToNextStep: function (e, value) {
        // to-do save data remotely

        this.setState({
            viewState: value,
            isActivitySelection: false
        });
    },


    renderTopNavigator: function () {
        var i = 1;
        var tabs = [
            {
                ctrCls: "",
                iconCls: "",
                name: (<div>
                    <div className="step">{S.getLocaleText("gradebookView.stepLabel")} {i++}</div>
                    <div className="step-text">{S.getLocaleText("gradebookView.defineBasicsLabel")}</div>
                </div>),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "",
                iconCls: "",
                name: (<div>
                    <div className="step">{S.getLocaleText("gradebookView.stepLabel")} {i++}</div>
                    <div className="step-text">{S.getLocaleText("gradebookView.defineComponentHeading")}</div>
                </div>),
                disabled: this.props.gradebook.isNew(),
                active: (this.state.viewState === 2),
                data: 2
            },
            {
                ctrCls: "",
                iconCls: "",
                name: (<div>
                    <div className="step">{S.getLocaleText("gradebookView.stepLabel")} {i++}</div>
                    <div className="step-text">{S.getLocaleText("gradebookView.fillScoresLabel")}</div>
                </div>),
                disabled: (this.isGradebookEmpty()),
                active: (this.state.viewState === 3),
                data: 3
            },
            {
                ctrCls: "",
                iconCls: "",
                name: (<div>
                    <div className="step">{S.getLocaleText("gradebookView.stepLabel")} {i++}</div>
                    <div className="step-text">{S.getLocaleText("gradebookView.viewGradeBookLabel")}</div>
                </div>),
                disabled: (this.isGradebookEmpty()),
                active: (this.state.viewState === 4),
                data: 4
            },
            {
                ctrCls: "",
                iconCls: "",
                name: (<div>
                    <div className="step">{S.getLocaleText("gradebookView.stepLabel")} {i++}</div>
                    <div className="step-text">{S.getLocaleText("gradebookView.publishGradeBookLabel")}</div>
                </div>),
                active: (this.state.viewState === 5),
                data: 5
            },
        ];

        return (
            <TabbedComponent tabs={tabs}
                             ctrCls={"tabs-container landing-page-tab-switcher center-tab-switch new-tabs-container"}
                             onTabSelection={this.onTabSelection}/>
        );
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({viewState: tabIndex});
    },


    textChange: function (text) {
        this.props.gradebook.setTitle(text);
    },

    setCustomComponentActivityName: function (text, selectedComponent) {
        selectedComponent.setCustomComponentActivityName(text);
    },

    isGradebookEmpty: function () {
        return (this.props.gradebook.gradebookComponents.length === 0);
    },

    isAllowedToMoveNext: function () {
        var isValid = true;

        if (this.state.viewState === 1 && this.props.gradebook.isNew()) {
            isValid = false;
        }
        if (this.state.viewState === 2 && this.isGradebookEmpty()) {
            isValid = false;
        }
        if (this.state.viewState === 4 && this.isGradebookEmpty()) {
            isValid = false;
        }
        if (this.state.viewState === 5) {
            isValid = false;
        }
        return (isValid);
    }
});
