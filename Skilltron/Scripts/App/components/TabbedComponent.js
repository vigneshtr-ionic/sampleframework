window.TabbedComponent = React.createClass({
    propTypes: {
        // array of config objects - each object to have a 'url' / 'data' property for purposeful use
        tabs: React.PropTypes.array.isRequired,
        ctrCls: React.PropTypes.string,
        onTabSelection: React.PropTypes.func,
        onClose: React.PropTypes.func,
        uniqueId: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onTabSelection: Utils.emptyFn,
            onClose: Utils.emptyFn,
            uniqueId: ""
        };
    },

    render: function () {
        var tabsHtml = [], subTabsHtml = [], tabItemWidth = 100 / this.props.tabs.length;

        this.props.tabs.forEach(function (tabConfig, i) {
            var { tabUniqueId } = tabConfig;
            var tabItemCls = "tab-item " + (tabConfig.ctrCls || ""), tabIcon = "", iconExist = false;
            if (tabConfig.active === true) {
                tabItemCls += " active-tab";
                subTabsHtml = tabConfig?.subTabs?.map(function(subTabConfig, j){
                                return <div key={j + 1} className={"sub-tab-item {0}".format(subTabConfig.active ? "active-tab" : "")} onClick={()=>{ !subTabConfig.active && this.props.onTabSelection(j + 1, subTabConfig.data) }}>
                                            <div>{subTabConfig.name}</div>
                                        </div>
                }, this)
            }
            var onTabSelection = this.triggerTabSelection;
            if (tabConfig.disabled === true) {
                tabItemCls += " disabled-tab";
                onTabSelection = Utils.emptyFn;
            }
            if (tabConfig.iconCls !== "" && tabConfig.iconCls) {
                tabIcon = <AppIcon iconCls={tabConfig.iconCls} ctrCls="tab-item-icon"/>;
                iconExist = true;
            }
            var closeBtn = "";
            if (typeof tabConfig.isClosable !== "undefined" && tabConfig.isClosable) {
                var me = this;
                closeBtn = <AppButton
                    clickHandler={function (e) {
                        e.stopPropagation();
                        me.onClose(tabConfig.data);
                    }}
                    buttonCls="cancel-button"
                    buttonIconCls="icon-close-delete"/>;
            }

            var renderTabCount =  typeof(tabConfig.count) !== "undefined" && tabConfig.count !== null ? (
                <div className={"tab-count"}>{tabConfig.count}</div>
            ) : "";
            tabsHtml.push(
                <div key={i + 1} style={{width: tabItemWidth + "%"}} className={tabItemCls} data-tabindex={i}
                     onClick={onTabSelection} title={tabConfig.title}
                     data-dz-unique-id={tabUniqueId ? `tab-item-1743698115092-${tabUniqueId}` : undefined}>
                    <div className={"tab-item-text text-center"}>
                        {tabIcon}
                        <span className={!iconExist?"tab-item-text":""}>{tabConfig.name}</span>
                        {renderTabCount}
                    </div>
                    {closeBtn}
                </div>);

        }, this);
        var dataDzUniqueId=this.props.uniqueId ? `tab-component-${this.props.uniqueId}` : undefined

        var tabsToRender = <div className={"tabs-container " + this.props.ctrCls} data-dz-unique-id={dataDzUniqueId}>
                            {tabsHtml}
                        </div>
        if(subTabsHtml?.length > 0){
            return (<div data-dz-unique-id={dataDzUniqueId}>
                        {tabsToRender}
                        <div className={"sub-tabs-container"}>
                            {subTabsHtml}
                        </div>
                    </div>)
        }
        return tabsToRender;
    },

    onClose: function (tabNumber) {
        this.props.onClose(tabNumber);
    },
    triggerTabSelection: function (e) {
        e.stopPropagation();
        var tabIndex = parseInt(e.currentTarget.getAttribute("data-tabindex"));
        var tabConfig = this.props.tabs[tabIndex];

        // If selected tab is already active, do nothing
        if (tabConfig.active === true) {
            return;
        }

        if (tabConfig.url) {
            if (tabConfig.captureBackNav === true) {
                sessionStorage.setItem(
                    Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
            }
            Skilltron.app.AppHelper.navigateToUrl(tabConfig.url);
        } else if (tabConfig.data) {
            this.props.onTabSelection(tabIndex + 1, tabConfig.data || null);
        }
    }

});
