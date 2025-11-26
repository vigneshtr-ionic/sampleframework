Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.FilterHelper = React.createClass({
    propTypes: {
        filterItems: React.PropTypes.array.isRequired,
        ctrCls: React.PropTypes.string,
        onSelect: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onSelect: Utils.emptyFn
        };
    },

    render: function () {
        var filterItemsHtml = [];

        this.props.filterItems.forEach(function (filterItem, i) {
            var filterItemCls = "filter-item {0}".format(filterItem.itemCls || ""), handler = this.handleClick;
            if (filterItem.nonSelectable) {
                filterItemCls += " not-selectable";
                handler = Utils.emptyFn;
            }
            if (filterItem.active === true) {
                filterItemCls += " active-filter";
            }
            var iconDisplay = "";
            if (filterItem.iconCls) {
                iconDisplay =
                    <AppIcon ctrCls="filter-item-icon" iconCls={filterItem.iconCls} isNewIcon={filterItem.isNewIcon} isFontIcon={filterItem.isFontIcon}/>;
            }
            filterItemsHtml.push(
                <li key={i + 1} title={filterItem.name}
                    className={"{0} {1}-filter-item".format(filterItemCls, filterItem.name.split(" ").join("-"))}
                    onClick={handler} data-index={i}>
                    <div className="filter-handle"></div>
                    <div className="filter-item-content">
                        {iconDisplay}
                        <div className="filter-item-name">{filterItem.name}</div>
                    </div>
                </li>);
        }, this);
        return (
            <ul className={"filters-container " + this.props.ctrCls}>
                {filterItemsHtml}
            </ul>
        );
    },

    handleClick: function (e) {
        var index = parseInt(e.currentTarget.getAttribute("data-index")),
            filterItem = this.props.filterItems[index];
        this.props.onSelect(filterItem, index);
    }

});