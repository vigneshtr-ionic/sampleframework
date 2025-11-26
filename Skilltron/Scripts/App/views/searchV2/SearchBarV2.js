Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.searchV2");

SkilltronUI.view.searchV2.SearchBarV2 = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        placeholder: React.PropTypes.string,
        userContext: React.PropTypes.number,
        isArtifactSearchEnabled: React.PropTypes.bool,
        excludeContentSuggestions:React.PropTypes.bool

    },

    view : function(){
        return (<div className="skill-search-container">
            <div className="new-search-view">
                <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())}>
                    <search-bar
                        id="search-bar"
                        ref="newSearchBar"
                        className="search-view"
                        placeHolder={this.props.placeholder || S.getLocaleText("exploreView.searchArtifactInputPlaceHolder")}
                        searched={this.props.inputSearchtext?.trim().length > 0 && this.props.inputSearchtext !== "*"}
                        value={this.props.inputSearchtext}
                        token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                        baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                        currentPage={Skilltron.app.AppHelper.getCurrentHashPath()}
                        currentTabId={1}
                        excludeContentSuggestions={this.props.excludeContentSuggestions}
                        userContext={this.props.userContext}
                        isArtifactSearchEnabled={this.props.isArtifactSearchEnabled ? true : null}
                    />
                </search-wrapper>
            </div>
        </div>)
    },

    render: function () {
        return this.view();
    },
})
