Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardActivityCreationView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        isLearner: React.PropTypes.bool.isRequired,
        forceActivityTracking: React.PropTypes.bool,
        activityId: React.PropTypes.number.isRequired,
        moduleId: React.PropTypes.number,
        activity: React.PropTypes.object,
        onDone: React.PropTypes.func,
        isNew: React.PropTypes.bool, // "True" when new flashcard is being created,
        defaultToAnalyticsMode: React.PropTypes.bool,
        estimatedDuration:React.PropTypes.number,
        onDoneValidator:React.PropTypes.func,
        durationManipulatorRenderer:React.PropTypes.func,
        moduleType: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            forceActivityTracking: true,
            onDone: Utils.emptyFn,
            defaultToAnalyticsMode: false,
            estimatedDuration:0,
            onDoneValidator:Utils.emptyFn,
            durationManipulatorRenderer:Utils.emptyFn,
            moduleType: null
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1- Creation 2 - Analytics
            flashActivity: null,
            activeItem: null,
            currentPageIndex: 0,
            usageAnalyticsModel: null,
            usageTimestamp: new Date().valueOf(),
            isMandatory: false
        };
    },

    componentDidMount: function () {
        this._isMounted=true;
        // Event to handle close button in Creation
        Skilltron.app.AppHelper.bind("corporateflow:activityCreationClosed", this.onDone);
        var me = this;
        var getFlashcardActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/getFlashCardActivity/{0}/{1}/{2}"
                .format(this.props.activityId, this.props.forceActivityTracking, this.props.isLearner)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (activityData) {
                if(me._isMounted){
                    if (me.props.isLearner || me.props.forceActivityTracking) {
                        var analyticsId = JSON.parse(activityData).analyticsId;
                        if (analyticsId) {
                            Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", analyticsId);
                        }
                    }
                    var flashActivity = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(activityData));
                    me.setState({
                        flashActivity: flashActivity,
                        isMandatory: flashActivity.isMandatory,
                        usageAnalyticsModel: new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                            activityItemsCount: flashActivity.flashcardPages.length,
                            previousUsageAnalytics: flashActivity.usageAnalytics
                        }),
                        viewState: (me.props.defaultToAnalyticsMode) ? 2 : me.state.viewState,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    }, function () {
                        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
                        if (this.props.isLearner && !this.state.flashActivity.isComplete) {
                            this.moveUserToSlideFromPreviousUsage();
                        }
                        if (showUsageProgress) {
                            if (Heuristix.support.isMobilePhone()) {
                                var progressBar = new ProgressBar.Line("#usage-progress", {
                                    color: "#33a356",
                                    trailColor: "#d8dedf",
                                    strokeWidth: 0.5,
                                    trailWidth: 0.5,
                                    duration: 2000,
                                    easing: 'easeInOut'
                                });
                            } else {
                                var progressBar = new ProgressBar.Circle("#usage-progress", {
                                    color: "#33a356",
                                    strokeWidth: 15,
                                    trailColor: "#d8dedf",
                                    trailWidth: 15,
                                    duration: 500
                                });
                            }
                            me.setState({
                                progressBar: progressBar
                            }, me.updateCurrentUsageAnalytics);
                        } else {
                            me.updateCurrentUsageAnalytics();
                        }
                    });
                }

            }
        });
        getFlashcardActivity.submitRequest();
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentWillUnmount: function () {
        this._isMounted=false;
        Skilltron.app.AppHelper.unbind("corporateflow:activityCreationClosed", this.onDone);
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.defaultToAnalyticsMode) {
            this.setState({
                viewState: 2
            })
        }
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="lesson-planning light-background"
                                            iconCls="icon-flashcards"
                                            displayMsg={S.getLocaleText("flashCardView.fetchInProgress")}/>);
    },

    showData: function () {
        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
        var canEditSettings = this.props.user.canEditActivitySettings(this.props?.moduleType) && !this.props.isLearner;
        var canEdit = !this.props.isLearner && this.props.user.canEditActivity(this.state.flashActivity, this.props?.moduleType) && (!this.state.flashActivity.isPublished || this.props.isNew);
        var progressIndicator = "";
        if (showUsageProgress) {
            if (Heuristix.support.isMobilePhone()) {
                progressIndicator = (
                    <span id="usage-progress"/>
                );
            } else {
                var completionIndicator = "";
                if (this.state.flashActivity.isComplete || this.state.usageAnalyticsModel.isUsageComplete()) {
                    completionIndicator = <AppIcon ctrCls="completed" iconCls="icon-correct"/>;
                }
                progressIndicator = (
                    <div className="progress-box">
                        {completionIndicator}
                        <div id="usage-progress"/>
                    </div>
                );
            }
        }

        var swipeableviews = (
            <SwipeableViews enableMouseEvents={this.state.activeItem === null} onChangeIndex={this.onPageSlide}
                            index={this.state.currentPageIndex} style={{height: "100%"}} slideStyle={{height: "100%"}}>
                {
                    this.state.flashActivity.flashcardPages.map(function (page, index) {
                        var isDeletionOverlayVisible = false;
                        if (this.state.currentPageIndex === index) {
                            isDeletionOverlayVisible = this.state.displayDeleteConfirmation;
                        }
                        return (
                            <SkilltronUI.view.FlashcardActivityPageView
                                key={page.pageId}
                                activityId={this.props.activityId}
                                onSelectCurrentItem={this.updateActiveItem}
                                isDeletionOverlayVisible={isDeletionOverlayVisible}
                                onItemDeletion={this.removePageItem}
                                activeItem={this.state.activeItem}
                                canEdit={canEdit}
                                user={this.props.user}
                                deleteCurrentPage={this.deleteCurrentPage}
                                isLearner={this.props.isLearner}
                                cancelDeletion={this.removeDeletionOverlay}
                                flashCardPage={page}/>
                        )
                    }, this)
                }
            </SwipeableViews>
        );

        var buttonContainer = "";
        if (!this.props.isLearner) {
            var mandatoryButton = "", saveButton = "", deletePageButton = "", durationManipulator = "",
                analyticsBtn = "";
            if (canEdit) {
                saveButton = (
                    <AppButton buttonLabel="common.saveButton" buttonIconCls="icon-save" buttonCls=""
                               clickHandler={this.saveFlashActivity} disabled={this.state.activeItem !== null}/>
                );

                if (this.state.flashActivity.flashcardPages.length > 1) {
                    deletePageButton = (
                        <AppButton buttonLabel={S.getLocaleText("flashCardView.deletePage")} buttonIconCls="icon-trash"
                                   buttonCls="delete-page-button secondary-button"
                                   clickHandler={this.displayDeletionOverlayForPage}/>
                    );
                }

            }
            if (canEditSettings) {
                var mandatoryOptionOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateMandatoryOption/{0}/{1}".format(
                        this.state.flashActivity.activityId, !this.state.isMandatory
                    )),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET
                });
                mandatoryButton = (
                    <SkilltronUI.view.activity.OptionManipulator ctrCls="hidden-xs mandatory-manipulator"
                                                                 isOptionAllowed={this.state.isMandatory}
                                                                 callBack={this.updateMandatoryState}
                                                                 optionText={S.getLocaleText("documentActivityView.learnerAnalyticsView.isMandatory")}
                                                                 saveOperation={mandatoryOptionOperation}/>
                );


                durationManipulator = this.props.durationManipulatorRenderer();
            }

            if (this.state.flashActivity.isPublished && !this.props.user.isK12Segment()) {
                analyticsBtn = <AppButton buttonLabel={"common.analytics"} buttonIconCls="icon-analytics"
                                          clickHandler={this.viewAnalytics}/>;
            }

            buttonContainer = (
                <div className="bottom-button-container">
                    {durationManipulator}
                    {mandatoryButton}
                    {saveButton}
                    {deletePageButton}
                    {analyticsBtn}
                    <AppButton buttonLabel="common.doneButton" buttonCls="action" buttonIconCls="icon-okay"
                               clickHandler={this.onDoneWithValidator}/>
                </div>
            );

        } else {
            var completionPercentage = this.state.usageAnalyticsModel.getUsageCompletionPercentage(true);
            var isActivityCompleted = this.state.flashActivity.isComplete || completionPercentage === 100;
            buttonContainer = (
                <div className="bottom-button-container">
                    <AppButton buttonLabel="common.doneButton" buttonCls="action" buttonIconCls="icon-okay"
                               disabled={!isActivityCompleted}
                               clickHandler={this.props.onDone}/>
                </div>
            )

        }
        var singlePageCls = "";
        if (this.state.flashActivity.flashcardPages.length === 1) {
            singlePageCls = "hide-delete-button";
        }

        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = <div className="flashcard-activity empty-data">
                <SkilltronUI.view.FlashcardPageOverview
                    onClickAddPage={this.addNewPageToActivity}
                    flashActivity={this.state.flashActivity}
                    onSelectPage={this.changePageIndex}
                    canEdit={canEdit}
                    activePageIndex={this.state.currentPageIndex}
                    isLearner={this.props.isLearner}/>
                <div className={"wrapper " + singlePageCls}>
                    {swipeableviews}
                    {progressIndicator}
                    {buttonContainer}
                </div>
            </div>;
        } else if (this.state.viewState === 2) {
            toRender = <SkilltronUI.view.ActivityAnalyticsView moduleId={this.props.moduleId}
                                                               onBack={this.backToCreation}
                                                               activity={this.props.activity}
                                                               activityId={this.props.activityId}/>;
        }

        return (
            <div className={"activity-container flashcard-activity-v1"}>
                <div className={"activity-title"}>
                    {this.props.activity.name}
                </div>
                {toRender}
            </div>
        );
    },
    onDoneWithValidator:function(e){
        if(this.props.onDoneValidator()){
            this.onDone(e);
        }
    },

    viewAnalytics: function () {
        this.setState({
            viewState: 2
        });
    },

    backToCreation: function () {
        this.setState({
            viewState: 1
        });
    },

    showEmptyData: function () {
        return (
            <div/>
        );
    },

    updateActiveItem: function (activeItem, callback) {
        this.setState({activeItem: activeItem}, function () {
            if (callback) {
                callback();
            }
        });
    },

    displayDeletionOverlayForPage: function () {
        this.setState({displayDeleteConfirmation: true});
    },
    removeDeletionOverlay: function () {
        this.setState({displayDeleteConfirmation: false})
    },

    addNewPageToActivity: function () {
        var newlyCreatedPage = this.state.flashActivity.addNewPage();
        this.setState({currentPageIndex: this.state.flashActivity.flashcardPages.length - 1});
    },

    saveFlashActivity: function () {
        var flashActivityObjectToSave = {
            activityId: this.props.activityId,
            isValid: this.state.flashActivity.isFlashcardActivityValid(),
            flashcardPages: []
        };
        this.state.flashActivity.flashcardPages.map(function (page) {
            var pageObjectToSave = Utils.extend({}, page);
            if (page.isNew) {
                pageObjectToSave.pageId = 0;
            }
            pageObjectToSave.pageItems = page.pageItems.map(function (item) {
                var itemToSave = Utils.extend({}, item);
                if (item.isNew) {
                    itemToSave.pageItemId = 0;
                }
                var serializedContent = item.getSerializedContent();
                itemToSave.itemContent = serializedContent;
                return itemToSave;
            });
            flashActivityObjectToSave.flashcardPages.push(pageObjectToSave);
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.saveInProgress")});

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/saveFlashCardActivity"),
            parameterString: JSON.stringify(flashActivityObjectToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();

                var newFlashcardActivity = new Skilltron.model.flashcard.FlashcardActivity(JSON.parse(data));
                me.setState({
                    flashActivity: newFlashcardActivity
                });
            }
        });
        saveOperation.submitRequest();
    },

    onPageSlide: function (index, indexLatest) {
        this.setState({
            currentPageIndex: index,
            activeItem: null,
            displayDeleteConfirmation: false
        }, this.updateCurrentUsageAnalytics);
    },

    changePageIndex: function (pageIndex) {
        this.setState({
            currentPageIndex: pageIndex - 1,
            displayDeleteConfirmation: false
        }, this.updateCurrentUsageAnalytics);
    },

    deleteCurrentPage: function () {
        var flashActivity = this.state.flashActivity,
            pageToDelete = flashActivity.flashcardPages[this.state.currentPageIndex];
        this.state.flashActivity.removePageFromActivity(pageToDelete);
        var me = this;
        var postDeleteAction = function () {
            if (me.state.flashActivity.flashcardPages.length === 0) {
                //to-do now activity contains zero pages
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    flashActivity: flashActivity,
                    displayDeleteConfirmation: false
                });
            } else {
                me.setState({
                    flashActivity: flashActivity,
                    displayDeleteConfirmation: false
                }, function () {
                    me.changePageIndex(me.state.flashActivity.flashcardPages.length);
                });
            }
        };

        if (pageToDelete.isNew) {
            postDeleteAction.call(this);
        } else {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.deletePageInProgress").format(this.state.currentPageIndex + 1)});
            var pageDeleteOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/deletePage/{0}/{1}"
                    .format(this.props.activityId, pageToDelete.pageId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = JSON.parse(data);
                    postDeleteAction.call(me);
                }
            });
            pageDeleteOperation.submitRequest();
        }
    },

    removePageItem: function (pageId, pageItemToRemove) {
        var flashActivity = this.state.flashActivity;
        var page = flashActivity.flashcardPages.find(function (page) {
            return page.pageId === pageId;
        });

        var deletedPageItem = page.deletePageItem(pageItemToRemove);
        if (deletedPageItem.isNew) {
            this.setState({
                flashActivity: flashActivity
            });
        } else {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("flashCardView.deleteItemOnPageInProgress").format(this.state.currentPageIndex + 1)});

            var me = this;
            var pageDeleteOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/deletePageItem/{0}/{1}/{2}"
                    .format(this.props.activityId, pageId, deletedPageItem.pageItemId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = JSON.parse(data);
                    me.setState({
                        flashActivity: flashActivity
                    });
                }
            });
            pageDeleteOperation.submitRequest();
        }
    },
    updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;
        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        var now = new Date().valueOf();
        const timeSpent = Math.max(now - this.state.usageTimestamp, 0);
        usageAnalyticsModel.updateCurrentUsageAnalytics(this.state.currentPageIndex + 1, timeSpent);
        this.setState({
            usageAnalyticsModel: usageAnalyticsModel,
            usageTimestamp: now
        });
        var showUsageProgress = this.props.forceActivityTracking || this.props.isLearner;
        if (showUsageProgress) {
            var completionPercentage = usageAnalyticsModel.getUsageCompletionPercentage(true);
            if (this.state.flashActivity.isComplete || completionPercentage === 100) {
                this.state.progressBar.animate(1, {
                    duration: 250,
                    step: function (state, circle) {
                        circle.setText("");
                    }
                });
            } else if (completionPercentage < 100) {
                var fraction = completionPercentage / 100;
                this.state.progressBar.animate(fraction, {
                    duration: 500,
                    step: function (state, circle) {
                        // circle.setText("{0}%".format((circle.value() * 100).toFixed(0)));
                    }
                });
            }
        }
        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            markComplete: (!this.state.flashActivity.isComplete && usageAnalyticsModel.isUsageAlreadyComplete() || usageAnalyticsModel.isUsageComplete())
        });
    },

    onDone: function () {
        this.saveFlashActivity();
        this.props.onDone({
            activityVolume: this.state.flashActivity.flashcardPages.length,
            estimatedDuration: this.props.estimatedDuration,
            isMandatory: this.state.isMandatory,
            isActivityValid: this.isFlashcardActivityValid()
        });
    },

    isFlashcardActivityValid: function () {
        return this.props.user.isK12Segment() || this.state.flashActivity.isFlashcardActivityValid();
    },

    updateMandatoryState: function (state) {
        this.setState({
            isMandatory: state
        });
    },


    moveUserToSlideFromPreviousUsage: function () {
        // in case activity has 5 slides and user consumed slide 1,2 and 5. in that case, below logic will move user to slide no 3
        var pageIndex = this.state.usageAnalyticsModel.aggregatedPreviousUsageAnalytics.findIndex(function (usage) {
            return (usage === 0);
        });
        this.setState({
            currentPageIndex: pageIndex
        });
    }
});
