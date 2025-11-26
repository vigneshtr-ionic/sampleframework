Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.TeamCategoryCardView = React.createClass({

    propTypes: {
        cardData: React.PropTypes.object.isRequired,
        loadingState: React.PropTypes.number,
        clickHandler: React.PropTypes.func,
        isProgressbarItem: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            loadingState: 2,
            isProgressbarItem: false
        };
    },

    render: function () {
        return (
            <div className={"col-xs-12 card-content {0}".format(this.props.loadingState === 2 ? "" : "loading-view")}
                 onClick={this.props.loadingState === 2 ? this.props.clickHandler : Utils.emptyFn}
                 key={new Date().valueOf()}>
                <div className={"col-xs-12 card-row"}>
                    <div className={"card-item  text-center col-xs-6"}>
                        <AppIcon iconCls={"icon-peers"}/>
                        <div className={"card-info show-loading-placeholder"}>
                            {S.getLocaleText("teamsView.cardLearnersHeading").format(this.props.loadingState === 2 ? this.props.cardData.userCount : 0)}
                        </div>
                    </div>
                    <div className={"card-item skill-card text-center col-xs-6"}>
                        <AppIcon iconCls={"icon-skill-loading"}/>
                        <div className={"card-info show-loading-placeholder"}>
                            {S.getLocaleText("teamsView.cardSkillsHeading").format(this.props.loadingState === 2 ? this.props.cardData.skillCount : 0)}
                        </div>
                    </div>
                </div>
                <div className={"col-xs-12 card-row"}>
                    <div className={"card-item  text-center col-xs-6"}>
                        <AppIcon iconCls={"icon-modules"}/>
                        <div className={"card-info show-loading-placeholder"}>
                            {S.getLocaleText("teamsView.cardModulesHeading").format(this.props.loadingState === 2 ? this.props.cardData.moduleCount : 0)}
                        </div>
                    </div>
                    <div className={"card-item  text-center col-xs-6"}>
                        {this.props.loadingState === 2
                            ? (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                        animationDuration={1400} trailAccent="accent1"
                                                                        progressElementType="Circle"
                                                                        value={this.props.loadingState === 2 ? Math.round(this.props.cardData.completionRatio) : 0}
                                                                        identifier={"{0}-for-skill-{1}".format(this.props.cardData.userCount + new Date().valueOf(), this.props.cardData.managerType)}
                                                                        height={50} width={50} strokeWidth={10}/>)
                            : (<div className="progressDisplay-placeholder"></div>)
                        }
                        <div
                            className="show-loading-placeholder">{"{0}% Completion Ratio".format(this.props.loadingState === 2 ? Math.round(this.props.cardData.completionRatio) : 0)}</div>
                    </div>
                    {/*<div className={"card-item  text-center col-xs-6"}>
                        <AppIcon iconCls={"icon-timer"}/>
                        <div className={"card-info"}>
                            {"{0} minutes of Learning".format(this.props.cardData.timeSpent)}
                        </div>
                    </div>*/}
                </div>
            </div>);
    }
});
