Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserSearchFilterConfiguration = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {},

    getDefaultProps: function () {
        return {};
    },

    componentDidMount: function () {
        var me = this;
        var getSearchFilterConfigurationOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getSearchFilterConfiguration"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var searchConfiguration = JSON.parse(data);
                me.setState({
                    loadingState: (data === '') ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    searchConfigurationMetaData: searchConfiguration.searchConfigMetadata,
                    orgMetaDefinitions: searchConfiguration.orgMetaDefinitions
                });
            }
        });
        getSearchFilterConfigurationOperation.submitRequest();
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", "Retrieving configuration for search...", true);
    },
    showEmptyData: function () {
        return false;
    },

    showData: function () {
        //{this.state.searchConfigurationMetaData}

        var configItems = [];
        configItems.push({
            key: 'userName',
            name: 'UserName',
            isDisabled: true,
            isChecked: true,
            searchable: true,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        });
        configItems.push({
            key: 'userFullName',
            name: 'Full Name',
            isDisabled: true,
            isChecked: true,
            searchable: true,
            filterable: false,
            type: Skilltron.model.ColumnType.STRING
        });
        var searchableMetaData = JSON.parse(this.state.searchConfigurationMetaData);

        this.state.orgMetaDefinitions.forEach(function (orgMetaDefinition) {
            var currentItem = searchableMetaData.find(function (metaItem) {
                return metaItem.name === orgMetaDefinition.fieldName
            });
            configItems.push({
                key: orgMetaDefinition.fieldName.charAt(0).toLowerCase() + orgMetaDefinition.fieldName.slice(1),
                name: orgMetaDefinition.fieldName,
                isDisabled: false,
                isChecked: currentItem != undefined ? true : false,
                searchable: currentItem != undefined ? currentItem.searchable : false,
                filterable: currentItem != undefined ? currentItem.filterable : false,
                type: Skilltron.model.ColumnType.STRING
            });
        });

        var ctrCls = "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8"
            + " data-input-form user-search-filter-configuration";

        var metaFieldItems = configItems.map(function (configItem) {
            return ( <li className="list-item orgnaization-meta-item">
                <SkilltronUI.util.Checkbox cls="enabled-status" checked={configItem.isChecked}
                                           disabled={configItem.isDisabled}/>
                <div className="app-level-role-description">
                    {configItem.name}
                </div>
            </li>);
        });
        return (<div
            className="">
            <div className="text-center form-heading">User Search-filter configuration</div>
            <div className="user-search-filter-configuration-container">
                <ul>
                    {metaFieldItems}
                </ul>
            </div>
        </div>);
    }
});