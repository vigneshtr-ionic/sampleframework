import React from 'react';
import LearningProgressWidget from "../../views/corporate/learningProgressWidget/LearningProgressWidget";
import CacheRefreshWrapper from '../cacheRefresh/CacheRefreshWrapper';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.WidgetContainer = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        ctrCls: React.PropTypes.string,
        toRender: React.PropTypes.any.isRequired,
        renderProps: React.PropTypes.any.isRequired,
        title: React.PropTypes.string.isRequired,
        style: React.PropTypes.object,
        helpText: React.PropTypes.string,
        helpVideo: React.PropTypes.object,
        user: React.PropTypes.object,
        isViewAllRequired: React.PropTypes.bool,
        refsId: React.PropTypes.string,
        logSender: React.PropTypes.string,
        widgets: React.PropTypes.array,
        userContext: React.PropTypes.number,
        setUpdatedWidgets: React.PropTypes.func,
        canShowHeader: React.PropTypes.bool
    },

    toBeLoadInitially: 2,

    getDefaultProps: function () {
        return {
            ctrCls: "",
            helpText: "",
            helpVideo: {},
            isViewAllRequired: false,
            toLazyLoadData: true,
            style: null,
            refsId: "",
            setUpdatedWidgets: Utils.emptyFn,
            canShowHeader: true
        };
    },

    getInitialState: function () {
        return {
            title: undefined,
            count: 0,
            lazyLoadTitle: true,
            searchText: "",
            onRender: {
                showViewAll: false,
                additionalItemsToRender: [],
                renderLearningCompletionProgress: [],
                fullscreenAdditionalItems: [],
                includeSearchFilter: false,
                isEmptyWidget: false
            }
        };
    },

    componentDidMount: function () {
        this.toBeLoadInitially= this.props.user.isNewLearnerLandingPageEnabled() ? 2 : 3;
        
        if (!this.props.renderProps.isFullScreen) {
            Heuristix.appEvents.bind("corporateflow:learnerLandingScroll", this.onLearnerLandingPageScroll);
            if (this.props.renderProps.index === 0) {
                var me = this;
                setTimeout(function () {
                    me.onLoadInitialWidgets();
                }, 300);
            }
        }
    },

    componentWillUnmount: function () {
        if (!this.props.renderProps.isFullScreen) {
            Heuristix.appEvents.unbind("corporateflow:learnerLandingScroll", this.onLearnerLandingPageScroll);
        }
    },

    render: function () {
        var isLazyLoadEnabled = this.state.lazyLoadTitle;
        var title = this.state.title || this.props.title, zeroCountCls = "", emptyWidgetCls = "", additionalCls = "";
        var logInfo = {
            module: "LANDING PAGE",
            logSender: this.props.logSender,
            logText: this.props.logSender + " Loaded"
        }
        if (this.state.count > 0) {
            title = "{0} ({1})".format(title, this.state.count);
        } else if (this.state.count === 0) {
            zeroCountCls = "zero-count";
        }
        if(this.state.onRender.isEmptyWidget) {
            emptyWidgetCls = "empty-widget-cls"
        }
        let widgetBody;

        if(this.props.renderProps?.componentId === 'personalizedSkillsView' && this.props.user.getLxpConfigurations()?.isEnabled) {
            if(this.props.user.isChatStyleLxpOnboarding()){
                additionalCls = this.props.ctrCls +' Personalized-skills-widget-v2';
            }
            widgetBody = (
                <SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
                    ref={this.props.refsId}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onRendered={this.onRendered}
                    landingPageRoute = {
                        this.props.user.isChatStyleLxpOnboarding()?SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGETV2:
                        SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGET}
                />
            )
        } else if (this.props.renderProps?.componentId === Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS) {
            widgetBody = (
                <LearningProgressWidget
                    ref={this.props.refsId}
                    {...this.props.renderProps}
                    updateWidgetTitle={this.updateTitle}
                    onRendered={this.onRendered}/>
            );
        } else {
            widgetBody = (
                <this.props.toRender {...this.props.renderProps}
                                     ref={this.props.refsId}
                                     logInfo={logInfo}
                                     backToLanding={this.backToLanding}
                                     isUnderWidgetContainer={true}
                                     updateWidgetTitle={this.updateTitle}
                                     updateWidgetCount={this.updateCount}
                                     userContext={this.props.userContext}
                                     onRendered={this.onRendered}/>);
        }
        if (this.props.renderProps.isFullScreen) {
            widgetBody = <div className={"body-below-full-screen-header"}>{widgetBody}</div>;
        }

        const renderer = (
            <div id={this.props.renderProps.componentId}
                 className={"widget-container {0} {1} {2} {3}".format(this.props.ctrCls, zeroCountCls, emptyWidgetCls, additionalCls)}
                 style={this.props.style}>
                {this.props.renderProps.isFullScreen ? this.renderBreadCrumb(title) :
                    <div className={`${this.props.canShowHeader? "": "hide-header"} widget-top-bar-container {0}`.format(isLazyLoadEnabled ? "loading-view" : "")}>
                        {this.renderWidgetHeading(title)}
                    </div>
                }
                {widgetBody}
            </div>);

        return (
            this.props.renderProps?.componentId === Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS 
                ? (
                <CacheRefreshWrapper widgetTitle={title} componentId={Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS} user={this.props.user} >
                    {renderer}
                </CacheRefreshWrapper>)
                : renderer
        );
    },

    onLoadInitialWidgets: function () {
        var widgets = this.props.widgets;
        var toBeLoadedNextWidgets = widgets.slice(0, this.toBeLoadInitially);
        toBeLoadedNextWidgets.forEach(function (widget) {
            Heuristix.appEvents.fire("corporateflow:learnerWidgetInView", widget);
        })
    },

    renderAdditionalItems: function (additionalItems) {
        if (additionalItems.length > 0) {
            return additionalItems.map(function (item) {
                return item;
            });
        } else {
            return "";
        }
    },

    onLearnerLandingPageScroll: function () {
        if (!this.props.user.isNewLearnerLandingPageEnabled() && this.isComponentInView()) {
            var widgets = this.props.widgets;
            var currentWidgetIndex = widgets.findIndex(function (widget) {
                return widget === this.props.renderProps.componentId
            }, this);
            var startIndex = currentWidgetIndex - this.toBeLoadInitially <= 0 ? 0 : currentWidgetIndex - this.toBeLoadInitially;
            var toBeLoadedNextWidgets = widgets.slice(startIndex, currentWidgetIndex + this.toBeLoadInitially);
            toBeLoadedNextWidgets.forEach(function (widget) {
                Heuristix.appEvents.fire("corporateflow:learnerWidgetInView", widget);
            })
        }
    },

    isComponentInView: function () {
        var ctrRef = document.getElementById(this.props.renderProps.componentId);
        if (ctrRef) {
            var rect = ctrRef.getBoundingClientRect();
            var top = Math.floor(rect.top);
            var right = Math.floor(rect.right);
            var left = Math.floor(rect.left);
            var dimension = Skilltron.app.AppHelper.isRtl() ? left : right;
            var isComponentInView = (
                top <= (window.innerHeight || document.documentElement.clientHeight) &&
                dimension <= (window.innerWidth || document.documentElement.clientWidth)
            );
            return isComponentInView;
        }
        return false;
    },

    checkAndRenderViewAllButton: function () {
        if (this.state.onRender.showViewAll && this.props.isViewAllRequired && !this.props.renderProps.isFullScreen) {
            return (
                <AppButton
                    clickHandler={this.navigateToFullScreenView.bind(null, this.props.renderProps.componentId, this.props.renderProps.viewState, this.props.renderProps.accordionState)}
                    buttonLabel="common.viewAllButton"
                    buttonCls={"view-all-btn cta-button"}
                />
            );
        } else {
            return "";
        }

    },

    navigateToFullScreenView: function (widgetKey, viewState, accordionState) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.WIDGET_ID, widgetKey)
        if (widgetKey === "developmentPlan") {
            viewState = viewState || 1;
            accordionState = accordionState || 0;
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/{0}/{1}/{2}".format(widgetKey, viewState, accordionState));
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/{0}".format(widgetKey));
        }
    },

    renderWidgetHeading: function (title) {
        var isLazyLoadEnabled = this.state.lazyLoadTitle;
        var isHelpTextAvailable = !!this.props.helpText;
        var isVideoUrlAvailable = !!this.props.helpVideo.videoUrl;

        return (
            <div className="heading-container">
                <div
                    className={"widget-top-bar-heading {0}".format(isLazyLoadEnabled ? "show-loading-placeholder" : "")}>
                    <div className="widget-title">
                        <div className="widget-title-text"  
                             data-dz-unique-id={`widget-title-text-1743766626404-button`}>
                             {title}</div>
                        <div className="widget-title-border"/>
                    </div>
                    {isHelpTextAvailable &&
                        <div className="tooltip-ctr">
                            <AppIcon iconCls={"icon-help2"} ctrCls={"widget-help"}/>
                            <div className="tooltip-text">{this.props.helpText}</div>
                        </div>}
                    {isVideoUrlAvailable &&
                        <a target={'_blank'} href={this.props.helpVideo.videoUrl} className="help-video">
                            <AppButton buttonIconCls={"icon-video"} buttonCls={"widget-help"}/>
                        </a>}
                </div>
                {this.state.onRender.gotLearningProgressData ? this.state.onRender.renderLearningCompletionProgress : ''}
                <div className="button-container additional-items-container">
                    {this.renderAdditionalItems(this.state.onRender.additionalItemsToRender)}
                    {this.checkAndRenderViewAllButton()}
                </div>
            </div>);
    },

    backToLanding: function () {
        const navigateToWidget = () =>  {
            if(this.props.user.isNewLearnerLandingPageEnabled()) {
                const isLearnerLandingPage = Skilltron.app.AppHelper.getCurrentHashPath() == "/l/landingpage";
                if(isLearnerLandingPage){
                    Skilltron.app.AppHelper.fire("corporateflow:scrollToWidget", Skilltron.app.AppHelper.getLatestViewedWidget());
                }
            }
        }
        this.refs.navBackButton.goBack(null, null, true, navigateToWidget); // Setting this to true, To nav back to Previous history
        
    },

    renderBreadCrumb: function (current) {
        return (
            <div className={"full-screen-header bread-crumb"}>
                <SkilltronUI.util.BackNavigationControl ref={"navBackButton"}
                                                        ctrCls={"close-icon init-poisitioned-backbtn"}
                                                        onBack={this.backToLanding}/>
                <div className="source current element"> {current}</div>
                <div className="additional-items-container">
                    {this.state.onRender.includeSearchFilter && this.renderSearchForm()}
                    {this.renderAdditionalItems(this.state.onRender.fullscreenAdditionalItems)}
                </div>
            </div>);
    },

    updateTitle: function (title) {
        this.setState({
            title: title
        });
    },

    renderSearchForm: function () {
        var renderClearIcon = "";
        if (this.state.searchText) {
            renderClearIcon = (
                <div className={"clear-search"} onClick={this.clearSearch}>
                    <AppIcon isNewIcon={true} iconCls="corp-close-icon"/>
                </div>
            );
        }
        return (
            <div className="widget-search-container">
                <form onSubmit={this.triggerSearch} className={"search-form"}>
                    <div className={"search-container"}>
                        <AppIcon ctrCls="search-icon" iconCls={"learner-search-icon"}/>
                        <input
                            type="text"
                            placeholder={S.getLocaleText("personalisedSkillsView.searchPlaceholderText")}
                            className={"search-input"}
                            onChange={this.setSearchText}
                            value={this.state.searchText}
                        />
                        {renderClearIcon}
                    </div>
                </form>
            </div>
        );
    },


    setSearchText: function (e) {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        });
    },

    clearSearch: function (e) {
        this.setState({
            searchText: ""
        }, function () {
            this.triggerSearch();
        });

    },

    triggerSearch: function (e) {
        e?.preventDefault();
        this.refs[this.props.refsId].triggerSearch(this.state.searchText);
    },


    updateCount: function (count) {
        this.setState({
            count: count
        });
    },

    onRendered: function (onRender) {
        //console.log("Widget children ", this.props.toRender.displayName, " is render successfully");
        var showViewAll = Boolean(onRender) ? onRender.showViewAll || false : false;
        var includeSearchFilter = Boolean(onRender) ? onRender.includeSearchFilter || false : false;
        var additionalItemsToRender = Boolean(onRender) ? onRender.additionalItemsToRender || [] : [];
        var renderLearningCompletionProgress = Boolean(onRender) ? onRender?.renderLearningCompletionProgress || [] : [];
        var fullscreenAdditionalItems = Boolean(onRender) ? onRender.fullscreenAdditionalItems || [] : [];
        var gotLearningProgressData = Boolean(onRender) ? onRender.gotLearningProgressData || false : false;
        var isEmptyWidget = Boolean(onRender) ? onRender.isEmptyWidget || false : false;
        var newRenderState = {
            showViewAll: showViewAll,
            additionalItemsToRender: additionalItemsToRender,
            includeSearchFilter: includeSearchFilter,
            fullscreenAdditionalItems: fullscreenAdditionalItems,
            gotLearningProgressData: gotLearningProgressData,
            isEmptyWidget: isEmptyWidget,
            renderLearningCompletionProgress: renderLearningCompletionProgress
        };
        this.setState({
            lazyLoadTitle: false,
            onRender: newRenderState
        }, function () {
            const canRemoveOnEmpty = !this.props.user.isNewLearnerLandingPageEnabled() && isEmptyWidget;
            if (onRender && (onRender.canRemoveWidget === true || canRemoveOnEmpty)) {
                Skilltron.app.AppHelper.fire("corporateflow:learnerWidgetToRemove", this.props.renderProps.componentId);
            }
            this.props.setUpdatedWidgets(this.props.renderProps?.componentId);
        });
    }

});
