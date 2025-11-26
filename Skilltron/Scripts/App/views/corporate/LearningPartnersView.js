Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");
import {SearchVersions} from "../../model/enum/SearchVersions";

SkilltronUI.view.corporate.LearningPartnersView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isFullScreen:false
        };
    },

    getInitialState: function () {
        return {
            partners: [],
        };
    },

    componentDidMount: function () {
        this._fetched=false;
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView",this.onWidgetInView);
        if(this.props.isFullScreen){
            this.getLearningPartners();
        }
    },
    componentWillUnmount:function(){
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView",this.onWidgetInView);
    },

    onWidgetInView:function(widgetId){
        if(widgetId==="learningPartnersView"){
            if(!this._fetched){
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getLearningPartners();
            }
        }
    },

    getLearningPartners:function(){
        this._fetched=true;
        var me=this;
        var learnerSearchPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        var getLearningPartnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/analytics/getLearningPartners?isUserOnNewSearch=${learnerSearchPreference == SearchVersions.CEREBRO}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            loggingEnabled: this.props.user.isLoggingEnabled(),
            logSender: "LearningPartners",
            userName: this.props.user.userName,
            dbPointer: this.props.user.dbPointer,
            callback: function (responseText) {
                me.logLoadedTime()
                var partners = JSON.parse(responseText);
                
                if (partners.length > 0) {
                    partners.sort(function (p1, p2) {
                        return p1.displayOrder - p2.displayOrder;
                    });
                    me.props.updateWidgetCount(partners.length);
                    me.setState({
                        partners: partners,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    })
                }
                var onRender={
                    isEmptyWidget: partners.length === 0,
                    showViewAll: partners.length > 0
                };
                me.props.onRendered(onRender);
            }

        });
        getLearningPartnersOperation.submitRequest();
    },

    showData: function () {
        if(this.props.isFullScreen){
            return this.renderPartnersInFullScreen();
        }
        return this.renderModules();
    },

    showEmptyData: function() {
        return (
            <SkilltronUI.util.EmptyDataView key={1}
                                            displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                                            ctrCls={"empty-learner-widget-view"}
                                            displayAddBtn={false}
                                            iconCls="empty-learner-widget"
                                            isNewIcon={true}/>
        )
    },

    showFetchingMessage: function () {
        return this.renderModules();
    },

    renderPartnersInFullScreen:function(){
        var partnersToRender=this.state.partners.length>0 ? this.state.partners: this.getMockData();
        var partnerCardSize={
            height:367,
            width:277,
            margin:20
		};
		var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;

        return (
            <div className="full-screen-learning-partners-ctr learning-partners-ctr">
                <SkilltronUI.util.ShowMoreWidget tag="div" rowsToShow={10} className="learning-partner-fullscreen-container flex-row-with-wrap" itemSize={partnerCardSize}>
                            {partnersToRender.map(function(partner){
                                return ( <SkilltronUI.view.exploration.LearningPartnersExplorationItemView
                                            key={partner.partnerId}
                                            user={this.props.user}
											partnerData={partner}
											isLoading={isLoading}
                                            />);
                            },this)}
                </SkilltronUI.util.ShowMoreWidget>
            </div>

            );

    },

    renderModules: function () {
        var toRender = [],
            partnerData = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ?
                this.state.partners : this.getMockData();
        var isLoading=this.state.loadingState===SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var partnerArray = partnerData;
        partnerArray.forEach(function (partnerObject) {
            toRender.push(
                <SkilltronUI.view.exploration.LearningPartnersExplorationItemView
                    key={partnerObject.partnerId}
                    user={this.props.user}
                    partnerData={partnerObject}
                    isLoading={isLoading}
                    />);
        }, this);

        return (
        <SkilltronUI.util.HorizontalScroller ctrCls="learning-partners-scroller" isLoading={isLoading}>
            <div className="learning-partners-ctr">
                <div className={"learning-partners-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")}>
                    {toRender}
                </div>
            </div>
        </SkilltronUI.util.HorizontalScroller>
        );
    },

    getMockData: function () {
        return [{
            "partnerCaption": "Udemy",
            "partnerDescription": "Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book.",
            "partnerKeyword": "Udemy",
            "imageUrl": null,
            "moduleCount": "",
            "partnerId": 1,
            "partnerName": "Udemy",
            "partnerMeta": null
        },
        {
            "partnerCaption": "HMM",
            "partnerDescription": "Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book.",
            "partnerKeyword": "HMM",
            "imageUrl": null,
            "moduleCount": "",
            "partnerId": 2,
            "partnerName": "HMM",
            "partnerMeta": null
        },
        {
            "partnerCaption": "Culture Wizard",
            "partnerDescription": "Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book.",
            "partnerKeyword": "Culture Wizard",
            "imageUrl": "",
            "moduleCount": "",
            "partnerId": 3,
            "partnerName": "Culture Wizard",
            "partnerMeta": null
        },
        {
            "partnerCaption": "Big Think Edge",
            "partnerDescription": "Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book.",
            "partnerKeyword": "Big Think Edge",
            "imageUrl": null,
            "moduleCount": "",
            "partnerId": 4,
            "partnerName": "Big Think Edge",
            "partnerMeta": null
        },];
    }
});
