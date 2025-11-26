import learnerLandingModuleExplorationPopup from "../../components/hoc/learnerLandingModuleExploration/learnerLandingModuleExplorationPopup";
import LearnerLandingPageHelper from "../../helpers/Learner/LearnerLandingPageHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const MyJourneyView = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        openModuleExplorerPopup: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        evaluationId: React.PropTypes.number,
        fullScreenComponent: React.PropTypes.string,
        widgetsToDisplay: React.PropTypes.array,
        pendingEvaluations: React.PropTypes.array,
        batchId: React.PropTypes.number,
        isPendingAssessmentAvailable: React.PropTypes.bool,
        ojtTakeItem: React.PropTypes.object,
        ojtConductItem: React.PropTypes.object,
        uiStateId: React.PropTypes.string,
        pendingRequestForApprover: React.PropTypes.bool,
        pendingRequestForLearner: React.PropTypes.bool,
        canRenderWidget: React.PropTypes.bool,
        setCanRenderWidget: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            openModuleExplorerPopup: false,
            moduleId: 0,
            batchId: 0,
            evaluationId: 0,
            fullScreenComponent: "",
            widgetsToDisplay: [],
            pendingEvaluations: [],
            isPendingAssessmentAvailable: false,
            ojtTakeItem: null,
            ojtConductItem: null,
            uiStateId: "learner-landing-page",
            pendingRequestForApprover: false,
            pendingRequestForLearner: false,
            canRenderWidget: true,
            setCanRenderWidget: Utils.emptyFn
        };
    },

    getInitialState: function () {
        this._scrollState = 0;
        this._isUserScrolled = false;
        this._renderedWidgetKeys = [];
        this.backToTopBtnRef = null
        return {
            updatedWidgets: []
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if ((this.props.openModuleExplorerPopup || nextProps.openModuleExplorerPopup) && (nextProps.moduleId !== 0 && nextProps.moduleId !== this.props.moduleId)) {
            var moduleId = (this.props.moduleId) ? this.props.moduleId : nextProps.moduleId;
            this.props.renderExplorerPopup(moduleId);
        }
    },

    componentDidMount: function () {
        if (this.props.openModuleExplorerPopup) {
            var moduleId = this.props.moduleId;
            this.props.renderExplorerPopup(moduleId);
        }
        Heuristix.appEvents.bind("corporateflow:learnerLandingScroll", this.getScrollState);

        if(window?.addEventListener && !this.props.fullScreenComponent) {
            const isBrowserSupportPassive = this.isBrowserSupportPassive();
            window.addEventListener("wheel", this.onMouseWheel, isBrowserSupportPassive ? { passive: true } : false);
        }
    },

    isBrowserSupportPassive() {   // https://developer.mozilla.org/en-US/docs/Web/API/EventTarget/addEventListener
        let supportsPassive = false;
        try {
            const options = {
                get passive() {
                    supportsPassive = true;
                    return false;
                },
            };
            window.addEventListener("testPassive", null, options);
            window.removeEventListener("testPassive", null, options);
        } catch (err) {
            supportsPassive = false;
        }
        return supportsPassive;
    },

    onMouseWheel () {
        this._isUserScrolled = true;
    },

    componentWillUnmount () {
        Heuristix.appEvents.unbind("corporateflow:learnerLandingScroll", this.getScrollState)
        if(window?.removeEventListener && !this.props.fullScreenComponent) {
            window.removeEventListener("wheel", this.onMouseWheel, { passive: true });
        }
    },

    getScrollState(scrollState) {
        this._scrollState = scrollState?.getScrollTop() || 0;
        this.checkAndToggleBackToTopBtn(this._scrollState);
    },

    render: function () {
        if (this.props.widgetsToDisplay.length > 0) {
            // var widgetsToRender=this.getWidgetsFromProps();
            return (
                <div className={" my-journey-view-container"}
                     ref={"myJourneyLandingPage"}>
                    {this.props.fullScreenComponent ?
                        this.renderCurrentWidgetInFullScreen(this.props.widgetsToDisplay) :
                        this.renderAllWidgets(this.props.widgetsToDisplay)}
                    {!this.props.fullScreenComponent && this.renderBackToTopButton()}
                </div>
            );
        } else {
            return null;
        }
    },

    renderCurrentWidgetInFullScreen: function (widgetIdentifiers) {
        const { user, canRenderWidget } = this.props;
        var currentWidgetId = widgetIdentifiers.find(function (widgetIdentifier) {
            return widgetIdentifier === this.props.fullScreenComponent;
        }, this);
        var widgetConfig = LearnerLandingPageHelper.getWidgetConfigSafely(user, currentWidgetId, canRenderWidget);
        var toRender = "";
        if (widgetConfig) {
            toRender = this.renderIndividualWidget(widgetConfig, true);
        } else {
            console.warn("Widget config cannot be fetched for " + currentWidgetId);
        }

        return toRender;
    },

    renderAllWidgets: function (widgetIdentifiers) {
        const { user, canRenderWidget } = this.props;
        var toRender = [];
        widgetIdentifiers.forEach(function (widgetIdentifier, index) {
            var widgetConfig = LearnerLandingPageHelper.getWidgetConfigSafely(user, widgetIdentifier, canRenderWidget);
            if (widgetConfig) {
                this._renderedWidgetKeys.push(widgetIdentifier);
                toRender.push(this.renderIndividualWidget(widgetConfig, false, index));
            }
        }, this);
        return toRender;
    },

    renderIndividualWidget: function (widgetConfig, isFullScreen, index) {
        //These are common props for the Widget Container
        const widgetComponent = Skilltron.model.CorporateWidgetIdentifiers[widgetConfig.componentId];

        if (!widgetComponent && !widgetComponent.componentClass) {
            throw widgetConfig + " is not a valid widget identifier. Please check your widget configuration";
        }

        const { CREATOR_ECONOMY } = Skilltron.model.CorporateWidgetKeys;

        let componentParams = {
            ...widgetComponent,
            user: this.props.user,
            userContext: this.props.userContext,
            isFullScreen: isFullScreen,
            componentId: widgetConfig.componentId,
            index: index,
            ref: widgetConfig.componentId
        };

        if (widgetConfig.componentId === "pendingEvaluations") {
            componentParams.pendingEvaluations = this.props.pendingEvaluations;
            componentParams.evaluationId = this.props.evaluationId;
            componentParams.isPendingAssessmentAvailable = this.props.isPendingAssessmentAvailable;
            componentParams.ojtTakeItem = this.props.ojtTakeItem;
            componentParams.ojtConductItem = this.props.ojtConductItem;
            componentParams.pendingRequestForApprover = this.props.pendingRequestForApprover;
            componentParams.pendingRequestForLearner = this.props.pendingRequestForLearner;
        }
        else if (widgetConfig.componentId === "developmentPlan") {
            componentParams.viewState = this.props.viewState;
            componentParams.accordionState = this.props.accordionState;
        }
        else if (widgetConfig.componentId === CREATOR_ECONOMY) {
            componentParams.setCanRenderWidget = this.props.setCanRenderWidget;
        }

        const widgetTitle = Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(widgetConfig, "title"));
        const widgetHelpText = Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(widgetConfig, "helpText"));
        const widgetCls = widgetComponent.widgetCtrCls;

        return (
            <SkilltronUI.util.WidgetContainer
                key={widgetConfig.componentId}
                refsId={widgetConfig.componentId}
                ctrCls={widgetCls}
                helpText={widgetHelpText}
                helpVideo={widgetConfig.helpVideo}
                title={widgetTitle}
                toRender={widgetComponent.componentClass}
                isViewAllRequired={widgetComponent.isViewAllRequired}
                renderProps={componentParams}
                user={this.props.user}
                logSender={widgetComponent.logSender}
                userContext={this.props.userContext}
                widgets={this.props.widgetsToDisplay}
                setUpdatedWidgets={this.setUpdatedWidgets}
                canShowHeader={widgetComponent.canShowHeader ?? true}
            />
        );
    },

    isToUpdateScrollByDifference () {
        const scrollValue = Skilltron.app.AppHelper.getUIState(this.props.uiStateId);
        const scrollDifference = Math.abs(this._scrollState - scrollValue?.top);
        // If the scroll difference is much higher / lower than the window height then the current widget is not in the viewport.
        // So we dont have to update scroll position
        const isUpdate = scrollDifference < (window?.innerHeight + (window?.innerHeight / 3));
        return isUpdate;
    },

    setUpdatedWidgets (widgetId) {
        this.setState((prevState) => ({
            updatedWidgets: [...new Set([...prevState.updatedWidgets, widgetId])]
        }), () => {
            const widgetKey = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.WIDGET_ID);
            const widgetIndex = this._renderedWidgetKeys.findIndex(id => id === widgetKey);
            const clickedWidgetPosition = widgetIndex + 1;
            const aboveWidgets = widgetIndex + (this._renderedWidgetKeys.length === clickedWidgetPosition ? 1 : 2);
            if (!this.props.fullScreenComponent) {
                const isUpdate = this.isToUpdateScrollByDifference();
                if ((this.state.updatedWidgets.length === aboveWidgets || this.state.updatedWidgets.length === clickedWidgetPosition) && !this._isUserScrolled && isUpdate) {
                    Skilltron.app.AppHelper.setScrollState();
                }
            }
        })
    },

    checkAndToggleBackToTopBtn (scrollValue) {
        const backToTopBtnThreshold = 800;
        if (!this.props.fullScreenComponent && this.backToTopBtnRef) {
            if (scrollValue > backToTopBtnThreshold) {
                this.setShowBackToTopBtn(true)
            } else {
                this.setShowBackToTopBtn()
            }
        }
    },

    setShowBackToTopBtn (value = false) {
        const classList = this.backToTopBtnRef.classList;
        const isShowing = classList.contains("show");
        if (isShowing !== value) {
            if (value) {
                classList.add("show")
            } else {
                classList.remove("show")
            }
        }
    },

    onBackToTop () {
        const scrollValue = { top: 1 };
        var scrollbar = document.getElementById("main-scrollbar");
        scrollbar.classList.add("on-scroll-top");
        Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbarPosition", scrollValue);
        scrollbar.classList.remove("on-scroll-top");
    },

    renderBackToTopButton () {
        return (
            <div ref={ref => this.backToTopBtnRef = ref}
                 className={`back-to-top-button`}
                 onClick={this.onBackToTop}>
                <span className="back-to-top-text">{S.getLocaleText("skillDetailedView.backToTop")}</span>
                <span className="back-to-top-icon-ctr">
                    <AppIcon iconCls="icon-down-arrow" ctrCls={"accordion-header-icon"}/>
                </span>
            </div>
        );
    }

});

SkilltronUI.view.corporate.MyJourneyView =  learnerLandingModuleExplorationPopup(MyJourneyView)