import { Component, PropTypes } from "react";
import { WidgetsInLeaderboard } from "../../model/enum/LeaderboardTypes";
import DisprzDropdown from "../../components/disprz-components/Dropdown/DisprzDropdown";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

class LeaderboardViewForDashboard extends Component {
    constructor(props) {
        super(props);

        this.state = {
            urlToLoad: "",
            showContestParticipantsDetails: false,
            activeContestList: [],
            selectedContestId: 0
        }
    }

    renderLeaderboardView = () => {
        const { renderOnlyXoxoIntegration, isLoading, renderTopUsersWithPoints, leaderboardData, renderUserListInLeaderboard, renderUserDetialWithPointsInDashboardView } = this.props;
        const currentUserData = isLoading ? leaderboardData[0] : this.props.currentUserData;
        return (
            <div className="leaderbaord-view-dashbaord">
                <div className="left-block">
                    {renderUserDetialWithPointsInDashboardView(currentUserData)}
                    {renderTopUsersWithPoints(leaderboardData)}
                    {renderOnlyXoxoIntegration(currentUserData, isLoading)}
                </div>
                <div className="right-block">
                    {renderUserListInLeaderboard(isLoading, leaderboardData)}
                </div>
            </div>
        )
    }

    renderContestAndBadges = (isLoading) => {
        var contestsConfiguration = this.props.user.getContestsConfig();
        return (
            <div className={"contest-and-badges {0}".format(isLoading ? "loading-view" : "")} data-dz-unique-id={`${this.getUniqueId()}-contest-view`}>
                {
                    isLoading?
                    <div className="show-loading-placeholder"></div>
                    :<SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdmin"}
                                                                ctrCls={"contest-for-dashbaord"}
                                                                pageUrl={"{0}#/contest-details".format(contestsConfiguration.contestsWebUrl)}
                                                                onMessageReceive={(data) => this.reactToContestsMsg(data, "contestAdmin")} />
                }
            </div>
        )
    }

    loadExternalPage = () => {
        var contestsConfiguration = this.props.user.getContestsConfig();
        if(this.state.showContestParticipantsDetails){
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-participant-list-overlay"}>
                        <div className="contest-listing">
                            <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdminExternal"}
                                pageUrl={"{0}#/{1}".format(contestsConfiguration.contestsWebUrl,this.state.urlToLoad)}
                                onMessageReceive={(data) => this.reactToContestsMsg(data, "contestAdminExternal")} />
                            <AppButton buttonCls="close-button" buttonIconCls="corp-close-icon" isNewIcon={true}
                                   clickHandler={this.unLoadExternalPage}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>
        }
        return "";

    }

    unLoadExternalPage = () => {
        this.setState({
            showContestParticipantsDetails: false,
            urlToLoad: ""
        })
    }

    setSelectedContest = (option) => {
        this.setState({
            selectedContestId: option.value 
        },() => {
            this.refs.contestAdmin.sendMessage({
                type: "selected-contest-id",
                selectedContestId: this.state.selectedContestId
            })
        })
    }

    renderAllContestDropDown = () => {
        if(this.state.activeContestList?.length > 0){
            return <div className="active-contest-list">
                <div className="contest-list-header">{S.getLocaleText('admin.administrationView.allActiveContest')}</div>
                <DisprzDropdown uniqueId={1739613249595}
                        items={this.state.activeContestList}
                        value={this.state.selectedContestId}
                        onChange={this.setSelectedContest}
                        canShowTickIcon={true}
                        />
            </div>
        }
    }  
    
    openContestHistory = () => {
        this.setState({
            urlToLoad: `contest-history/${this.props.user.userId}/web`,
            showContestParticipantsDetails: true
        })
    }

    renderContestHistory = () => {
        return <AppButton buttonCls={"secondary-button contest-history"} buttonLabel={S.getLocaleText("corpLandPageView.contestHistory")} clickHandler={this.openContestHistory}/>
    }

    reactToContestsMsg = (data, refKey) =>{
        data = data || {};
        const themeColor = LogoLoader.getLogoConfig()?.themeColor;
        switch(data.type){
            case "Contest-Listing-Request":
                this.refs[refKey].sendMessage({
                    type: "Contest-admin-access-token",
                    contestAdminData: {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        contestApi: Skilltron.app.AppHelper.getContestMicroServiceAPIUrl(""),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        themeColor,
                        user: {
                            userId: this.props.user.userId, 
                            userName: this.props.user.userName, 
                            dbPointer: this.props.user.dbPointer,
                            isLearnerDashboardEnabled: this.props.user.isLearnerDashboardEnabled()
                        }
                    }
                });
            break;
            case "show-data-in-external-iframe":
            case "Contest-Custom-Page-Url-Request":
                this.setState({
                    urlToLoad: data.urlToLoad,
                    showContestParticipantsDetails: true
                })
                break;
            case "active-contest-list":
                
                this.setState({
                    activeContestList: data?.activeContestList,
                    selectedContestId: data?.activeContestList?.[0]?.value || 0
                }, () => {
                    this.props.onRendered({
                        additionalItemsForHeaderToRender: this.props.additionalItemsForHeaderToRender,
                        additionalItemsToRender: [this.renderAllContestDropDown(), this.renderContestHistory()]
                    })
                })
                break;
            case "contest-empty":                
                var leaderboardConfig = this.props.user.getLeaderboardConfiguration();
                var isLeaderboardDisabled = leaderboardConfig.toDisableLeaderboardView || false;
                if(this.props.initialContestLoading && !isLeaderboardDisabled){
                    this.props.toggleLeaderBoardToBatches();
                }
                break;
        }
    }

    render() {
        const { selectedWidget } = this.props;
        return (
            <div className="leaderboard-contest-view">
                {this.loadExternalPage()}
                <div className="page-element">
                {
                    selectedWidget == WidgetsInLeaderboard.LEADERBOARD 
                    ? this.renderLeaderboardView()
                    : this.renderContestAndBadges(false)
                }
            </div>
        </div>
        )
    }

    getUniqueId = () => {
        return "leaderbaord-view-dashbaord-1743665620891";
    }

}

LeaderboardViewForDashboard.propTypes = {
    user: PropTypes.object.isRequired,
    isLoading: PropTypes.bool,
    currentUserData: PropTypes.object,
    leaderboardData: PropTypes.object,
    toggleLeaderBoardToBatches: PropTypes.func,
    selectedWidget: PropTypes.string,
    renderTopUsersWithPoints: PropTypes.func,
    onRendered: PropTypes.func,
    renderUserDetialWithPointsInDashboardView: PropTypes.func,
    renderOnlyXoxoIntegration: PropTypes.func,
    initialContestLoading: PropTypes.bool
}

LeaderboardViewForDashboard.defaultProps = {
    isLoading: true,
    currentUserData: null,
    leaderboardData: [],
    toggleLeaderBoardToBatches: Utils.emptyFn,
    selectedWidget: WidgetsInLeaderboard.LEADERBOARD,
    renderTopUsersWithPoints: Utils.emptyFn,
    onRendered: Utils.emptyFn,
    renderUserDetialWithPointsInDashboardView: Utils.emptyFn,
    renderOnlyXoxoIntegration: Utils.emptyFn,
    initialContestLoading: false
}


export default withUniqueId(LeaderboardViewForDashboard);