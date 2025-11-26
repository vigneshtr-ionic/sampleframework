const { default: ContentCollectionHelper } = require("./helper/ContentCollectionHelper");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.contentCollection");

SkilltronUI.view.corporate.contentCollection.ContentCollectionWidget = React.createClass({

    propsTypes: {
        user: React.PropTypes.object,
        onRendered: React.PropTypes.func,
        isFullScreen : React.PropTypes.bool,
        isFromListing : React.PropTypes.bool
    },

    getInitialState: function(){
        const collectionId = parseInt(window.sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_DETAILED) || 0);
        window.sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_DETAILED);
        return {
            showLoader : this.props.isFullScreen || collectionId > 0,
            collectionId : collectionId,
            isViewAllMenuOpen: false,
            isEmptyWidget: false
        }
    },

    componentDidMount: function () {
        if(this.props.isFullScreen || this.state.collectionId > 0) {
            ReactDOM.findDOMNode(this.refs.contentCollection).addEventListener('load', this.hideLoader);
        }
        document.addEventListener('click', this.handleOutsideClick, true);
    },

    componentWillUnmount : function ()  {
        if(!this.state.isEmptyWidget){
            ReactDOM.findDOMNode(this.refs.contentCollection).removeEventListener('load', this.hideLoader);
            document.removeEventListener('click', this.handleOutsideClick, true);
        }
    },
    
    hideLoader : function () {
        this.setState({
            showLoader : false
        })
    },

    getModuleData: function (moduleId) {
       var me = this;
       var contentCollectionHelper = new ContentCollectionHelper(this.props.user)
        contentCollectionHelper.getModuleData(moduleId,function(moduleData) {
        me.openModule(moduleData)
        Skilltron.app.AppHelper.hideLoadingMask() 
       })
    },

    getArtifactData: function(moduleId){
        var me = this;
        var contentCollectionHelper = new ContentCollectionHelper(this.props.user)
        contentCollectionHelper.getArtifactData(moduleId, function(moduleData){
            me.openModule(moduleData)
            Skilltron.app.AppHelper.hideLoadingMask();
        })
    },

    openModule: function (module) {
        switch (module.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                if(module.moocPartnerId === Skilltron.model.MOOCPartners.Partners.HOSTED_DISPRZ_ORIGINALS){ // redirect route for disprzOriginals
                     Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}".format(module.moduleId));
                }else 
                    Skilltron.app.AppHelper.getPartnerRedirectUrl(module.moduleId).then(mooc =>{
                        if (mooc?.partnerRedirectUrl) {
                            Skilltron.app.AppHelper.openClassUrl(mooc?.partnerRedirectUrl);
                        }
                    });
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CONTENTCOLLECTION, false);
        }
    },

    toggleMenu: function(e) {
        e.stopPropagation();
        this.setState({
            isViewAllMenuOpen: !this.state.isViewAllMenuOpen
        }, () => this.updateWidget(false));
    },

    handleOutsideClick: function(e) {
        var viewAllMenu = document.getElementById("viewAllMenu")
        if(!this.state.isViewAllMenuOpen || viewAllMenu?.contains(e.target)) {
            return;
        }

        e.stopPropagation();
        this.setState({
            isViewAllMenuOpen: false
        }, () => this.updateWidget(false));
    },

    updateWidget: function(isEmptyWidget) {
        if(this.state.isEmptyWidget != isEmptyWidget) {
            this.setState({
                isEmptyWidget: isEmptyWidget
            })
        }

        var onRender = {
            isEmptyWidget: isEmptyWidget,
            showViewAll: this.props.isDashboardView ?? false,
            additionalItemsToRender: isEmptyWidget ? [] : [this.renderViewAllButton()],
        };
        this.props.onRendered(onRender);
    },

    getLearnerViewAllFilters: function() {
        return [
            {
                id: 1,
                label: S.getLocaleText("contentCollectionsView.openForAllText"),
            },
            {
                id: 2,
                label: S.getLocaleText("contentCollectionsView.curatedForMeText"),
            }
        ];
    },

    renderViewAllButton: function() {
        const handleViewAllNavigation = (filterValue) => {
            filterValue && window.sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_FILTER, filterValue);
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/contentCollection"); 
        }
        
        return (
            <div className='view-all-btn-container'>
                <button className="view-all-button" 
                        onClick={() => handleViewAllNavigation()}
                        data-dz-unique-id={"view-all-button-1743589900904-button"}>
                    <span className="app-button-label">{S.getLocaleText("common.viewAllButton")}</span>
                    <AppButton
                        buttonCls={'menu-icon'}
                        buttonIconCls={'icon-dropdown'}
                        buttonIconCtrCls={`arrow-icon ${this.state.isViewAllMenuOpen ? 'open' : ''}`} 
                        clickHandler={this.toggleMenu} 
                        uniqueId={1743590604229}
                    />
                </button>
                {
                    this.state.isViewAllMenuOpen && (
                        <ul id="viewAllMenu" className="menu-container">
                            {this.getLearnerViewAllFilters().map((item, index) => (
                                <li key={index} onClick={() => handleViewAllNavigation(item.id)} title={item.label} data-dz-unique-id={`viewAllMenu-option-1743589958164${index}-button`}>
                                    {item.label}
                                </li>
                            ))}
                        </ul>
                    )
                }
            </div>
        );
    },
    
    renderExternalPageView : function(){
        return <SkilltronUI.view.admin.ExternalPageView
        ctrCls={`v-span-viewport-below-top-bar gr-full-width ${this.props.isFullScreen ? 'content-collection-details-view' : ''}`}
        user={this.props.user} ref={"contentCollection"}
        onMessageReceive={this.reactToContentCollectionMsgs}
        pageUrl={Skilltron.app.AppHelper.getLxpSelfServiceWebUrl()}
        />
    },

    render: function(){
        if(this.state.isEmptyWidget)
            return this.showEmptyData();
        
        return  <div className={`corp-trainer-skills-iframe-container ${this.state.collectionId || this.props.isFullScreen ? 'iframe-fixed' : 'personalized-collection-widget'}`}>
                    {this.renderExternalPageView()}
                    {(this.state.collectionId > 0 || this.props.isFullScreen) && (
                    <div className={`loading-mask ${this.state.showLoader ? "show" : "hide"}`}>
                    <div className='loader'/>
                    <div className="message">{S.getLocaleText("common.loading")}</div>
                </div>)}
            </div>
    },

    showEmptyData: function() {
        return <SkilltronUI.util.EmptyDataView key={1}
                displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                ctrCls={"empty-learner-widget-view"}
                displayAddBtn={false}
                iconCls="empty-learner-widget"
                isNewIcon={true}/>
    },

    reactToContentCollectionMsgs : function (data) {
        var contentCollectionHelper = new ContentCollectionHelper(this.props.user, true);
        var defaultResponse = contentCollectionHelper.getDefaultResponseMessage();
        defaultResponse.isDashboardView = this.props.isDashboardView ?? false;
        data = data || {}
        switch(data.type) {
            case "growth-onboarding-data-request":
                const assignedToFilterString = window.sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_FILTER);
                if(assignedToFilterString) window.sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_FILTER);
                this.refs.contentCollection.sendMessage({
                    type: "content-collection-response",
                    msg: {
                        ...defaultResponse,
                        routeToLoad: this.state.collectionId > 0 
                                        ? "CONTENT_COLLECTION_DETAIL"
                                        : this.props.isFullScreen 
                                            ? "CONTENT_COLLECTION_LEARNER_VIEW_ALL" 
                                            : "CONTENT_COLLECTION_LEARNER_LANDING",
                        isLearnerLanding : !this.props.isFullScreen,
                        collectionId: this.state.collectionId,
                        learnerAssignedToFilter: assignedToFilterString ? [parseInt(assignedToFilterString)] : []
                    }
                });
                break;
                case "close-iframe" :
                     this.setState({
                        collectionId : 0
                     })
                    Skilltron.app.AppHelper.replaceUrl("/l/landingpage")
                break;
                case "lxpskillsservice-on-collection-learner-viewall-load" :
                     this.setState({
                        collectionId : 0
                     })
                    Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/contentCollection", true);
                break;
                case "collection-preview" :
                    var msg = data.msg;
                    if(msg){
                        Skilltron.app.AppHelper.replaceUrl(`/l/contentCollection/${msg?.collectionId}`, true);
                        this.setState({
                            collectionId : msg?.collectionId
                        })
                    }
                break;
                case "show-or-remove-widget":
                    var msg = data.msg;
                    if(msg){
                        this.updateWidget(msg?.removeWidget);
                    }
                break;
                case "lxpskillsservice-on-collection-learner-api-failure":
                    this.setState({
                        collectionId: 0
                     }, () => {
                         contentCollectionHelper.handleInaccessibleCollection();
                     });
                break;
                case "content-preview" :
                    var previewModule = data.msg;
                    if (previewModule.id) {
                        Skilltron.app.AppHelper.showLoadingMask({
                            text: S.getLocaleText("common.loading"),
                        });
                        contentCollectionHelper.handleContentPreview(previewModule,this.getArtifactData,this.getModuleData)
                    }
                break;

        }
    },

}) 