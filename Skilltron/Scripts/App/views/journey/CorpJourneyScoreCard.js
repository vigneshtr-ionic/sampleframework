Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpJourneyScoreCard = React.createClass({
    
    scoreCardData: null,
    scoreCardDataCopy: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        journeyData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object,
        scorecardId: React.PropTypes.object,
        canViewScoreCard: React.PropTypes.bool,
        isLearnerView: React.PropTypes.bool,
        onCloseScoreCard: React.PropTypes.func
    },

    getDefaultProps: function(){
        return {
            scorecardId: 0,
            isLearnerView: false,
            onCloseScoreCard: Utils.emptyFn,
            ctrCls: ""
        }
    },

    getInitialState: function(){
        return {
            canViewScoreCard: this.props.canViewScoreCard || false,
            templateUrl: ""
        }
    },

    render: function(){
        if(this.props.isLearnerView){
            return <div className="learner-journey-score-card-view">
                {this.renderTemplateView()}
            </div>
        }

        return <div className="journey-score-card-view">
                {this.renderTemplateView()}
                <SkilltronUI.view.admin.ExternalPageView key={"journey-scorecard"}
                                                        pageUrl={Skilltron.app.AppHelper.getStandardJourneyWebUrl("#/journey-scorecard")}
                                                        user={this.props.user} ref={"journeyScoreCard"}
                                                        onMessageReceive={this.reactToMessage}/>
                </div>
    },

    renderTemplateView: function(){

        if(this.state.canViewScoreCard){
            return <SkilltronUI.util.LocalizedOverlay ctrCls="score-card-preview">
                <SkilltronUI.view.admin.ExternalPageView key={"journey-scorecard-preview"}
                                                        ctrCls={"template-view"}
                                                        pageUrl={Skilltron.app.AppHelper.getStandardJourneyWebUrl("#/learner-journey-scorecard")}
                                                        user={this.props.user} ref={"journeyScoreCard"}
                                                        onMessageReceive={this.reactToMessage}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return ""
    },

    isJourneyScoreCardNotSaved: function(){
        return JSON.stringify(this.scoreCardData) !== JSON.stringify(this.scoreCardDataCopy)
    },

    reactToMessage: function(data){
        
        data = data || {};
        switch(data.type){
            case "journey-data-request":
                var reportViewFrame = this.refs.journeyScoreCard;
                var msg = {};
                msg.accessToken =  Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");
                msg.frontlineenablementMicroServiceAPIUrl = Skilltron.app.AppHelper.getFrontlineenablementMicroServiceAPIUrl("");
                msg.skillOrientedLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.themeColor = LogoLoader.getLogoConfig().themeColor;
                msg.logoIdentifier = LogoLoader.getLogoIdentifier();
                msg.journeyData = this.props.journeyData;
                msg.user = {
                    userId:this.props.user.userId,
                    dbPointer:this.props.user.dbPointer,
                    userName:this.props.user.userName,
                    firstName:this.props.user.firstName,
                    lastName:this.props.user.lastName
                }
                if(this.state.canViewScoreCard){
                    var logoConfig = LogoLoader.getLogoConfig();

                    msg.scoreCardPreviewProps = {
                        templateUrl: this.state.templateUrl,
                        isTrainerView: !this.props.isLearnerView,
                        clientLogo: logoConfig.toplogo,
                        scoreCardId: this.props.scorecardId
                    };
                }
                if (reportViewFrame) {
                    reportViewFrame.sendMessage({
                        type: "journey-data-response",
                        msg: JSON.parse(JSON.stringify(msg))
                    });
                }
            break;
            case "can-preview-score-card":
                var scoreCardMsg = data.msg
                this.setState({
                    canViewScoreCard: scoreCardMsg.canViewScoreCard,
                    templateUrl: scoreCardMsg.templateUrl
                }, this.props.onCloseScoreCard)
            break;
            case "get-score-card-data":
                var scoreCardMsg = data.msg;
                if(scoreCardMsg.scoreCardData){
                    this.scoreCardData = scoreCardMsg.scoreCardData;
                    let scoreCardDetails = scoreCardMsg.scoreCardData?.scoreCardDetails;
                    this.props.journeyData.setScoreCardId(scoreCardDetails?.scorecardId);
                    this.props.journeyData.setScoreCardMeta(scoreCardDetails?.scorecardMetadata);
                }
                if(scoreCardMsg.scoreCardDataCopy){
                    this.scoreCardDataCopy = scoreCardMsg.scoreCardDataCopy;
                }
            break;
        }
    }
})