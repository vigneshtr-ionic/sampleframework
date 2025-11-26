import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.buzz");

const MyBuzzPostsListingView = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        buzzType: React.PropTypes.number,
        contextId: React.PropTypes.number,
        programId: React.PropTypes.number,
        isCommonEntityFilterRequired: React.PropTypes.bool,
        canAddTeamBuzz: React.PropTypes.bool,
        isUserEnrolledToTeam: React.PropTypes.bool,
        createBuzzToTeam: React.PropTypes.func,
        isModuleLevelBuzz:React.PropTypes.bool,
        toShowOnlyContentFolders:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            createBuzzToTeam: Utils.emptyFn,
            buzzType: 1,
            contextId: 0,
            programId: 0,
            isCommonEntityFilterRequired: true,
            canAddTeamBuzz: false,
            isUserEnrolledToTeam:false,
            isModuleLevelBuzz:false,
            toShowOnlyContentFolders:false
        }
    },

    getInitialState: function () {
        return {
            createdNewPost: 0,
            currentBuzzType: 1
        };
    },

    render: function () {
        var buzzView = this.renderBuzzView();
        if (!this.props.isFullScreen) {
            return (
                <div className={"widget-buzz-view-container"}>
                        {this.renderBuzzViewForWidget()}
                </div>);
        }

        return (
            <div className={"all-buzz-container"}>
                <div className={"buzz-view-container"}>{/*
                    <AppButton buttonLabel={"Add Post"}
                               buttonCls={"create-new-buzz-button"}
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.navigateToUrl("/programs/0/buzz/creation");
                               }}/>*/}
                    {buzzView}
                </div>
            </div>);
    },

    renderBuzzView: function () {
        return <SkilltronUI.view.buzz.BuzzView user={this.props.user} userContext={this.props.userContext}
                                               key={this.state.createdNewPost}
                                               onRendered={this.props.onRendered}
                                               ctrCls={"my-buzz-posts-view"}
                                               contextId={this.props.contextId}
                                               shareType={this.props.shareType}
                                               buzzType={this.props.buzzType}
                                               toShowOnlyContentFolders={this.props.toShowOnlyContentFolders}
                                               isFullScreen={this.props.isFullScreen}
                                               canAddTeamBuzz={this.props.canAddTeamBuzz}
                                               isUserEnrolledToTeam={this.props.isUserEnrolledToTeam}
                                               uiStateId={"my-buzz-posts-view"}
                                               isCommonEntityFilterRequired = {this.props.isCommonEntityFilterRequired}
                                               isModuleLevelBuzz={this.props.isModuleLevelBuzz}
                                               programId={this.props.programId} isNewUI={true}
                                               createBuzzToTeam={this.props.createBuzzToTeam}/>;
    },

    renderBuzzViewForWidget: function () {
        return <SkilltronUI.view.buzz.CorpBuzzPostListingView  user={this.props.user}
                                                               userContext={this.props.userContext}
                                                               key={this.state.createdNewPost}
                                                               contextId={this.props.contextId}
                                                               logInfo={this.props.logInfo}
                                                               onRendered={this.onRendered}/>;
    },

    updateBuzzFeedLocally: function (savedBuzzPostItemId) {
        this.setState({
            createdNewPost: savedBuzzPostItemId
        });
    },

    onRendered: function (showViewAll) {
        this.props.onRendered(showViewAll)
    }

});

SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView = withUniqueId(MyBuzzPostsListingView, "my-buzz-post-listing-view")