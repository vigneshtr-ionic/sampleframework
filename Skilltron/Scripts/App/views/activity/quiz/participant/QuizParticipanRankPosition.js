Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantRankPosition = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        quizSummaryObject:React.PropTypes.any
    },
    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },
    componentDidMount:function(){
        var totalWidth = this.refs.rankDisplay.getBoundingClientRect().width;
        var participantInfo = this.refs.participantInfo, aheadInfo = this.refs.aheadInfo, behindInfo = this.refs.behindInfo, toppersInfo = this.refs.topperInfo;
        if(behindInfo && aheadInfo){
            var availableWidth = Math.abs(totalWidth -  (this.refs.topperInfo.getBoundingClientRect().width * 4) - parseInt(getComputedStyle(this.refs.aheadInfo).marginRight) - parseInt(getComputedStyle(this.refs.behindInfo).marginRight)- parseInt(getComputedStyle(this.refs.topperInfo).marginRight));
            var totalParticipants = this.props.quizSummaryObject.getBehindParticipantsCount() + this.props.quizSummaryObject.getAheadParticipantsCount();
            var behindInfoWidth =this.refs.topperInfo.getBoundingClientRect().width + (this.props.quizSummaryObject.getBehindParticipantsCount()/totalParticipants) * availableWidth;
            var aheadInfoWidth =this.refs.topperInfo.getBoundingClientRect().width + (this.props.quizSummaryObject.getAheadParticipantsCount()/totalParticipants) * availableWidth;
            behindInfo.style.width = behindInfoWidth + "px";
            aheadInfo.style.width = aheadInfoWidth + "px";
        }
    },
    render:function () {

        var summaryObj = this.props.quizSummaryObject;
        var topperScore = summaryObj.getTopperScore();
        var toppersCount = summaryObj.getToppersCount();
        var participantDetail = summaryObj.getParticipantDetail();
        var behindParticpants = summaryObj.getBehindParticipantsCount();
        var aheadParticipants = summaryObj.getAheadParticipantsCount();
        var isTopper = summaryObj.isTopper();
        var isLast = summaryObj.isLastRankParticipant();
        var totalParticipants =summaryObj.getTotalParticipants();

        var  topperPosition = "", participantClass="",topperparticipantImage ="";
        var behindandParticipantInfoDisplay=[],  aheadandToppersInfoDisplay=[],toppersInfo = [],rankDisplay =[];
        var userIamge = participantDetail.userImage ? <div className="image"
                                                           style={{backgroundImage: "url({0})".format(participantDetail.userImage)}}></div> :
                                                    <div className="thumbnail-name image">{this.getProfileAlias(participantDetail)}</div>;
        if(totalParticipants > 1) {
            if (isTopper) {
                participantClass = "participant-info";
                topperparticipantImage =  userIamge;
                if (toppersCount > 1) {
                    topperPosition = <span key="topper-info-display-1">{S.getLocaleText("quizView.participantView.participantRankPosition.amongToppersText").format(toppersCount)}</span>;
                }
                toppersInfo.push(<div key="topper-info-display-0" className="text text-center">{S.getLocaleText("quizView.participantView.participantRankPosition.topper")}
                    <div>{S.getLocaleText("quizView.participantView.participantRankPosition.yourScore").format(topperScore)}</div>
                    {topperPosition}
                </div>);
            }
            else {
                topperparticipantImage = <AppIcon iconCls="icon-topper" />;
                toppersInfo.push(<div key="topper-info-display-0" className="text text-center"><span
                    className="topper-info-display"> {S.getLocaleText("quizView.participantView.questionListing.toppersCount") .format(toppersCount)}   </span>
                <span>{S.getLocaleText("quizView.participantView.participantRankPosition.yourScore").format(topperScore)}</span></div>);
            }
            if (behindParticpants > 0) {
                behindandParticipantInfoDisplay.push(<div key="behind-info-display-0" ref="behindInfo"
                                                          className="behind-info text-center">
                    <div className="img-container"> <AppIcon iconCls="icon-turtle" /></div>
                    <div className="text text-center">{S.getLocaleText("quizView.participantView.questionListing.behindYou").format(behindParticpants)}
                    </div>
                </div>);
            }
        }
        if(!isTopper || totalParticipants >= 1) {
            behindandParticipantInfoDisplay.push(<div key="participant-display-0" ref="participantInfo" className="participant-info">
                <div className="img-container" >{userIamge}</div>
                        <div className="text text-center"><span className="text-uppercase topper-info-display">{S.getLocaleText("common.you")}</span> {S.getLocaleText("quizView.participantView.participantRankPosition.yourScore").format(participantDetail.score)}
                </div>
            </div>);
        }
        if(totalParticipants > 1){
            if(!isTopper) {
                aheadandToppersInfoDisplay.push(<div key="ahead-info-display-0" ref="aheadInfo"  className="ahead-info text-center">
                    <div className="img-container"><AppIcon iconCls="icon-hare" /></div>
                    <div className="text text-center">{isLast ? S.getLocaleText("common.all") : ""}{S.getLocaleText("quizView.participantView.participantRankPosition.allAheadYou").format(aheadParticipants)}</div>
                </div>);
            }
            aheadandToppersInfoDisplay.push(<div key="topper-info-0" ref="topperInfo" className={"toppers-info " + participantClass}>
                <div className="img-container">{topperparticipantImage}</div>
                {toppersInfo}
            </div>);
        }
        if(isTopper){
            rankDisplay.push(<div key="info-wrapper-0" className="col-wrap"> {behindandParticipantInfoDisplay} {aheadandToppersInfoDisplay} </div>);
        }
        else{
            rankDisplay.push(<div key="info-wrapper-0" className="col-wrap"> {behindandParticipantInfoDisplay} </div>);
            rankDisplay.push(<div key="info-wrapper-1" className="col-wrap"> {aheadandToppersInfoDisplay} </div>);
        }



        return(<div ref="rankDisplay" className={"rank-card "  + this.props.ctrCls}>
            {rankDisplay}
            </div>);
    },
    getFullName:function(user){
        return "{0} {1}".format(user.firstName, user.lastName);
    },
    getProfileAlias: function (user) {
        return this.getFullName(user).split(" ").map(function (nameParts) {
            return nameParts.length > 1 ? nameParts[0] : "";
        }).join('');
    }
});