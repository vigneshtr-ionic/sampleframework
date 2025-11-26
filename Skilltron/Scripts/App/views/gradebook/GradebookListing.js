Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.GradebookListing = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 : gradebook listing 2 : gradebook creation, 3: student drilldown
            selectedGradebook: new Skilltron.model.GradeBook({}),
            gradeList: [],
            displayPublishConfirmation: false,
            gradebookToPublish: null,
            isPublishMode: false
        };
    },

    componentDidMount: function () {
        var me = this;
        if (!Skilltron.model.User.isLearner(this.props.userContext)) {
            var getLessonsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesDetailWithSkillAndProgram?skillId={0}".format(this.props.courseId)),
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var skillResponse = JSON.parse(responseText);
                    me.setState({
                        programData: new Skilltron.model.Program({
                            programId: skillResponse.skillDetail.programId,
                            name: skillResponse.skillDetail.programName
                        }),
                        courseData: new Skilltron.model.Skill(skillResponse.skillDetail),
                        lessonCollection: skillResponse.modules.map(function (moduleItem) {
                            return new Skilltron.model.skill.SkillModule(moduleItem);
                        })
                    }, function () {
                        me.getGradebookListing();
                    });
                }
            });
            getLessonsOperation.submitRequest();

        } else {
            var getCourseDetailOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillDetailsById/{0}"
                    .format(this.props.courseId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var courseData = JSON.parse(responseText);
                    me.setState({
                        courseData: new Skilltron.model.Skill(courseData)
                    }, function () {
                        me.getGradebookListing();
                    });
                }
            });
            getCourseDetailOperation.submitRequest();
        }
    },

    getGradebookListing: function () {
        var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/gradebook/getGradebookListing?skillId={0}".format(this.props.courseId));
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/gradebook/getGradebookListingForStudent?skillId={0}".format(this.props.courseId));
        }
        var me = this;
        var getGradebookListing = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var gradeBookList = JSON.parse(responseText);

                var gradeList = gradeBookList.map(function (gradeBookItem) {
                    return new Skilltron.model.GradeBook(gradeBookItem);
                });

                me.setState({
                    loadingState: gradeList.length > 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    gradeList: gradeList
                });
            }
        });
        getGradebookListing.submitRequest();
    },

    showFetchingMessage: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls={this.props.ctrCls}
                                                displayMsg={S.getLocaleText("gradebookView.fetchingGradeBookMsg")}
                                                iconCls="icon-manage-activities"/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView
                ctrCls="grade-book-view position-relative v-span-viewport-below-top-bar gr-full-width"
                displayMsg={S.getLocaleText("gradebookView.emptyGradeBookLabel")}
                iconCls="icon-manage-activities"
                displayAddBtn={!Skilltron.model.User.isLearner(this.props.userContext)}
                onAdd={this.addNewGradebook}/>
        );
    },

    showData: function () {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        var buttonCls = (isLearner) ? "hide" : "";
        var searchWidgetCls = (this.props.user.isEducationCertificateEnabled() && !isLearner) ? "with-certificate" : "";

        var columns = [
            {
                cls: "col-xs-5",
                key: "name",
                name: S.getLocaleText("gradebookView.gradeBookNameLabel"),
                type: Skilltron.model.ColumnType.STRING
            },
            {
                cls: "col-xs-3 half-string-column",
                key: "lastRunOn",
                name: S.getLocaleText("gradebookView.lastRunOnLabel"),
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (gradebookItem) {
                    return gradebookItem.getLastRunOnDate();
                }
            },
            {
                cls: "col-xs-2 half-string-column",
                key: "status",
                name: S.getLocaleText("gradebookView.gradeStatusLabel"),
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (gradebookItem) {
                    return gradebookItem.isDraft() ? S.getLocaleText("gradebookView.gradeDraftStatusLabel") : S.getLocaleText("gradebookView.gradePublishedStatusLabel");
                }
            }
        ];

        if (this.props.user.isEducationCertificateEnabled() && !isLearner) {
            var me = this;
            columns.push({
                cls: "col-xs-2 ",
                key: "gradebookId",
                name: S.getLocaleText("gradebookView.certificateLabel"),
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (gradebookItem) {
                    if (!gradebookItem.isDraft()) {
                        if (gradebookItem.isCertificatePublished) {
                            return S.getLocaleText("gradebookView.publishedOnDateLabel").format(moment(gradebookItem.certificatePublishedOn).format("D MMM, Y"));
                        } else {
                            return <AppButton
                                buttonLabel={"gradebookView.publishCertificateLabel"}
                                clickHandler={me.showPublishConfirmation.bind(null, gradebookItem)}
                                buttonIconCls=""
                                buttonCls="overlay-close"/>
                        }
                    } else {
                        return "-";
                    }
                }
            });
        }


        if (this.state.viewState === 1) {
            return (
                <div
                    className={"row v-span-viewport-below-top-bar grade-book-view gradebook-fullscreen"}>
                    <div className={"full-screen-header"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"} />
                        <div
                            className={"header-title"}>{S.getLocaleText("gradebookView.gradeBookUnderCourseTitle").format(this.state.courseData ? this.state.courseData.name : "")}
                        </div>
                    </div>
                    <div className={"body-below-full-screen-header"}>
                        <SkilltronUI.util.SearchWidget
                            identifierColumn="gradebookId"
                            rowsData={this.state.gradeList}
                            key={this.state.gradeList.length}
                            columns={columns}
                            ctrCls={"grade-book-listing " + searchWidgetCls}
                            editable={!isLearner}
                            onEdit={this.openThisGradebook}
                            onRowSelection={this.openThisGradebook}
                            allowMultiSelect={false}
                            nonSelectable={!isLearner}
                            searchable={false}
                            deletable={true}
                            onDelete={this.deleteAndRemoveThisRow}
                            hideBottomButtons={true}/>
                        <div className={"button-ctr " + buttonCls}>
                            <AppButton
                                buttonLabel={"gradebookView.createNewGradeBookLabel"}
                                clickHandler={this.addNewGradebook}
                                buttonIconCls="icon-add"
                                buttonCls="overlay-close"/>
                        </div>
                        {this.renderPublishConfirmation()}
                    </div>
                </div>
            );
        } else if (this.state.viewState === 2) {
            return (<SkilltronUI.util.LocalizedOverlay ctrCls={"gradebook-display text-left"}>
                <SkilltronUI.view.gradebook.GradebookCreationView
                    courseId={this.props.courseId}
                    programData={this.state.programData}
                    courseData={this.state.courseData}
                    userContext={this.props.userContext}
                    isPublishMode={this.state.isPublishMode}
                    onPublish={this.onPublishCompletion}
                    user={this.props.user}
                    lessonCollection={this.state.lessonCollection}
                    gradebook={this.state.selectedGradebook}
                    onGradebookSaved={this.addNewlyCreatedGradebook}
                    onCancel={this.displayGradebookListing}/>
            </SkilltronUI.util.LocalizedOverlay>);
        } else {
            return (
                <SkilltronUI.view.gradebook.StudentScoreDrilldown
                    gradebook={this.state.selectedGradebook}
                    ctrCls="position-relative v-span-viewport-below-top-bar gr-full-width"
                    userContext={this.props.userContext}
                    courseId={this.props.courseId}
                    user={this.props.user}
                    onCancel={this.displayGradebookListing}
                />
            );
        }
    },

    showPublishConfirmation: function (gradebookItem) {
        this.setState({
            displayPublishConfirmation: true,
            gradebookToPublish: gradebookItem
        });
    },

    hidePublishConfirmation: function () {
        this.setState({
            displayPublishConfirmation: false,
            isPublishMode: false,
            gradebookToPublish: null
        });
    },

    renderPublishConfirmation: function () {
        var toReturn = "";
        if (this.state.displayPublishConfirmation) {
            toReturn = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("gradebookView.certificatePublishAlertMessage")}
                        onSubmit={this.publishCertificate}
                        onCancel={this.hidePublishConfirmation}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toReturn;
    },

    publishCertificate: function () {
        this.setState({
            isPublishMode: true,
            selectedGradebook: this.state.gradebookToPublish,
            viewState: 2
        });
    },

    onPublishCompletion: function (gradeBookId) {
        var gradebookList = this.state.gradeList;
        var updatedGradebook = gradebookList.find(function (item) {
            return (item.gradebookId === gradeBookId);
        });
        updatedGradebook.isCertificatePublished = true;
        updatedGradebook.certificatePublishedOn = moment();
        this.setState({
            displayPublishConfirmation: false,
            gradebookToPublish: null,
            isPublishMode: false,
            gradeList: gradebookList,
            viewState: 1
        });
    },

    addNewGradebook: function () {
        this.setState({
            viewState: 2,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            selectedGradebook: new Skilltron.model.GradeBook({courseId: this.props.courseId})
        });
    },

    addNewlyCreatedGradebook: function () {
        this.state.gradeList.push(this.state.selectedGradebook);
    },

    displayGradebookListing: function () {
        this.setState({
            viewState: 1,
            selectedGradebook: null
        });
    },

    openThisGradebook: function (toOpenGradeBookDetails) {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        var toOpenGradeBook = this.state.gradeList.find(function (gradebookItem) {
            return (gradebookItem.gradebookId === toOpenGradeBookDetails.gradebookId);
        });

        var updatedViewState = 2;
        if (isLearner) {
            updatedViewState = 3;
        }

        this.setState({
            viewState: updatedViewState,
            selectedGradebook: toOpenGradeBook
        });
    },

    deleteAndRemoveThisRow: function (gradebookItem) {
        var me = this;
        var deleteGradebookOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/deleteGradebook/{0}"
                .format(gradebookItem.gradebookId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var toRemoveGradebookIndex = me.state.gradeList.findIndex(function (item) {
                    return (item.gradebookId === gradebookItem.gradebookId);
                });
                me.state.gradeList.splice(toRemoveGradebookIndex, 1);
                me.setState({gradeList: me.state.gradeList});
            }
        });
        deleteGradebookOperation.submitRequest();


    }
});
