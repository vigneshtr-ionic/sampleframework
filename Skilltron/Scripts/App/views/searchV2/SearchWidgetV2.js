Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.searchV2");


SkilltronUI.view.searchV2.SearchWidgetV2 = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        skillId: React.PropTypes.number,
        inputSearchtext: React.PropTypes.string,
        isSkillPage: React.PropTypes.bool,
        showReportOption: React.PropTypes.bool,

    },

    view : function(){
        return (
        <div className={`new-search-view-ctr v-span-viewport-below-top-bar ${this.props.ctrCls}`}>
        <search-wrapper allTerminologies={JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology())} >
        <search-widget  id="new-search-widget"
                        ref="newSearchWidget"
                        term={this.props.inputSearchtext}
                        key={this.props.inputSearchtext}
                        token={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                        baseUrl={Skilltron.app.AppHelper.getSearchServiceUrl("")}
                        selectedFilters={JSON.stringify([
                            {
                                "fieldName": "skill_ids",
                                "options": [
                                    {
                                        "type": "normal",
                                        "value": `cs-${this.props.skillId}`
                                    }
                                ],
                                "searchTerm": "",
                                "isTruncated": false
                            }
                        ])}
                        isSkillPage={this.props.isSkillPage}
                        modularAPIUrl={Skilltron.app.AppHelper.getModularMonolithApiUrl("")}
                        showReportOption={this.props.showReportOption}
                    />
        </search-wrapper>
        </div>
        )
    },

    render: function () {
        return this.view();
    },
})

