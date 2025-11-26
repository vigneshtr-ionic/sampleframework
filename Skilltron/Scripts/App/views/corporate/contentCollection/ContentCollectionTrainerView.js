const { default: ContentCollectionHelper } = require("./helper/ContentCollectionHelper");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.contentCollection");

SkilltronUI.view.corporate.contentCollection.ContentCollectionTrainerView = React.createClass({

    propsTypes: {
        user: React.PropTypes.object,
        collectionId: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            toggleFullScreenView: Utils.emptyFn,
        }
    },

    getInitialState: function(){
        return{
            moduleData: null,
            showLoader: true,
        }
    },

    componentDidMount : function () {
        ReactDOM.findDOMNode(this.refs.contentCollection).addEventListener('load', this.hideLoader);

        if(this.props.collectionId > 0) {
            this.props.toggleFullScreenView(true);
            this.setState({
                showAsFullScreen : true
            });
        }
    },

    componentWillUnmount : function ()  {
        ReactDOM.findDOMNode(this.refs.contentCollection).removeEventListener('load', this.hideLoader);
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
            me.renderModuleDetails(moduleData);
            Skilltron.app.AppHelper.hideLoadingMask() 
        })
     },
 
     getArtifactData: function(moduleId){
         var me = this;
         var contentCollectionHelper = new ContentCollectionHelper(this.props.user)
         contentCollectionHelper.getArtifactData(moduleId, function(moduleData){
            me.renderModuleDetails(moduleData);
            Skilltron.app.AppHelper.hideLoadingMask();
         })
     },

    renderModuleDetails: function (module) {
        var isReadOnly = (!module.isAccessible || !module.canUserEditThisModule(this.props.user.userId) || module.isMOOCMOdule())
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isReadOnly={isReadOnly}
                                                                                openInNewTab={true}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                includeFiltersInResponse={true}
                                                                                />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    render: function(){
            return <div className="corp-trainer-skills-iframe-container content-collection">
                <SkilltronUI.view.admin.ExternalPageView
                user={this.props.user} ref={"contentCollection"}
                onMessageReceive={this.reactToContentCollectionMsgs}
                pageUrl={Skilltron.app.AppHelper.getLxpSelfServiceWebUrl()}/>
                <div className={`loading-mask ${this.state.showLoader ? "show" : "hide"}`}>
                    <div className='loader'/>
                    <div className="message">{S.getLocaleText("common.settingThingsUpMessage")}</div>
                 </div>
         </div>
    },

    reactToContentCollectionMsgs : function (data) {
        var contentCollectionHelper = new ContentCollectionHelper(this.props.user, false)
        var defaultResponse = contentCollectionHelper.getDefaultResponseMessage();
        data = data || {}
        switch(data.type) {
            case "growth-onboarding-data-request":
                this.refs.contentCollection.sendMessage({
                    type: "content-collection-response",
                    msg: {
                        ...defaultResponse,
                        routeToLoad: this.props.collectionId > 0 ? "CONTENT_COLLECTION_CREATION" : "CONTENT_COLLECTION_LISTING",
                        collectionId : this.props.collectionId,
                        isArtifactSearchEnabled : this.props.user.isArtifactSearchEnabled(),
                        contentCollectionConfig : JSON.stringify(this.props.user.getContentCollectionConfig())
                    }
                });
                break;
                case "lxpskillsservice-on-collection-learner-api-failure":
                    contentCollectionHelper.handleInaccessibleCollection();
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
                case "lxpskillsservice-on-collection-trainer-view-load":
                    Skilltron.app.AppHelper.replaceUrl("/t/trainerprogramsview/contentCollection", true);
                    this.props.toggleFullScreenView(false);
                    break;
                case "lxpskillsservice-on-collection-card-click":
                    Skilltron.app.AppHelper.replaceUrl("/t/trainerprogramsview/contentCollection/{0}".format(data.msg.collectionId), true);
                    this.props.toggleFullScreenView(true);
                    this.setState({
                        showAsFullScreen : true
                    })
                    break;
                case "lxpskillsservice-close-trainer-sidebar":
                    this.props.toggleFullScreenView(true);
                    break;
                case "go-home":
                    setTimeout(() => {
                        this.props.toggleFullScreenView(false);
                        this.setState({
                            showAsFullScreen : false
                        });
                    }, 300);
                    Skilltron.app.AppHelper.navigateToUrl('/t/trainerprogramsview/programs');
                    break;
        }
    },

}) 