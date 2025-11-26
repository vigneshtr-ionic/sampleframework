Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.GridWidget = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        columns: React.PropTypes.array.isRequired,
        rowsData: React.PropTypes.array,
        sortColumn: React.PropTypes.string,
        sortOrder: React.PropTypes.string,
        onSort:React.PropTypes.func,
        defaultEmptyValue: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            columns: [],
            onSort:Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            rowsData: this.props.rowsData,
            sortColumn: this.props.sortColumn || '',
            sortOrder: this.props.sortOrder || Skilltron.model.SortOrder.ASC
        };
    },

    render: function () {
        var rowsToShow = [],
            rows = this.getSortedRows();

        rows.forEach(function (rowInfo, rowindex) {
            rowsToShow.push(this.getSingleRow(rowInfo, rowindex));
        }, this);

        return (
            <div className={this.props.ctrCls + " grid-widget"}>
                <div className="widget-grid-ctr">
                    {this.getHeaderRow()}
                    <ul className="widget-grid">
                        {rowsToShow}
                    </ul>
                </div>
            </div>
        );
    },

    getSortedRows: function () {
        var rowsData = this.state.rowsData;
        if (this.state.sortColumn != '') {
            var sortColumn = this.state.sortColumn;
            var sortOrder = this.state.sortOrder;
            var sortColumnType = Skilltron.model.ColumnType.STRING;
            for (var i = 0; i < this.props.columns.length; i++) {
                if (this.props.columns[i].key == sortColumn) {
                    sortColumnType = this.props.columns[i].type;
                    break;
                }
            }

            var getValue = function (item) {
                switch (sortColumnType) {
                    case Skilltron.model.ColumnType.STRING:
                        return item[sortColumn] == null ? '' : item[sortColumn].toUpperCase();
                    case Skilltron.model.ColumnType.DATE:
                        return item[sortColumn] == null? '' : item[sortColumn].getTime();
                    case Skilltron.model.ColumnType.NUMBER:
                        return item[sortColumn] == null? 0 : item[sortColumn];
                }
            };

            rowsData.sort(function (a, b) {
                var firstValue = '';
                var nextValue = '';

                if (sortOrder == Skilltron.model.SortOrder.ASC) {
                    firstValue = getValue(a);
                    nextValue = getValue(b);
                } else {
                    firstValue = getValue(b);
                    nextValue = getValue(a);
                }
                if (firstValue < nextValue) {
                    return -1;
                }
                if (firstValue > nextValue) {
                    return 1;
                }

                // names must be equal
                return 0;
            }, this);
        }

        return rowsData;
    },

    getHeaderRow: function () {
        var columns = [];

        this.props.columns.forEach(function (columnCfg, i) {
            if (columnCfg.sortable) {

                var sortorder = this.state.sortOrder == Skilltron.model.SortOrder.ASC ? Skilltron.model.SortOrder.DESC : Skilltron.model.SortOrder.ASC;
                var ctrCls = this.state.sortColumn == columnCfg.key ? "sort-{0}".format(this.state.sortOrder) : "sort-asc-disabled";

                columns.push(
                    <div className={columnCfg.cls + " row-item"} key={"header-col-{0}".format(i + 1)}>
                        <div className="header-text"
                             onClick={this.changeSortOrder.bind(this, columnCfg.key, sortorder)}>
                            <div className="sortable-header-text" title={columnCfg.name}>
                                {columnCfg.name}
                            </div>
                            <div className="sortable-icon">
                                <AppIcon iconCls="icon-join" ctrCls={ctrCls}/>
                            </div>
                        </div>
                    </div>
                );
            } else {
                columns.push(
                    <div className={columnCfg.cls + " row-item"} key={"header-col-{0}".format(i + 1)}>
                        {columnCfg.name}
                    </div>
                );
            }
        }, this);

        return (
            <div className="header-row clearfix" key="headerRow">
                {columns}
            </div>);
    },

    changeSortOrder: function (sortColumn, sortOrder) {
        this.setState({
            sortOrder: sortOrder,
            sortColumn: sortColumn
        },this.props.onSort);
    },

    getSingleRow: function (rowInfo, rowIndex) {
        var columns = [];
        this.props.columns.forEach(function (columnCfg, index) {
            var columnValue = this.getColumnValue(rowInfo, columnCfg);
            var clickableClass = "", clickAction = Utils.emptyFn;
            if (this.isClickable(rowInfo, columnCfg)) {
                clickableClass = " clickable-item";
                if (typeof columnCfg.onClick === "function") {
                    clickAction = columnCfg.onClick;
                }
            }
            var columnText = (columnValue != "" && typeof columnValue != 'undefined' && columnValue != null) ? columnValue : (this.props.defaultEmptyValue)?this.props.defaultEmptyValue:S.getLocaleText("widgets.searchWidget.emptyValue");
            var colCls = (columnValue != "" && typeof columnValue != 'undefined' && columnValue != null) ? "" : " greyout ";
                columns.push(
                <div className={columnCfg.cls + " row-item" + clickableClass + colCls}
                     key={"row-{0}-col-{1}".format(rowIndex, index + 1)}
                     onClick={clickAction.bind(this, rowInfo, columnCfg)}>
                    {columnText}
                </div>
            );
        }, this);
        var ctrCls = "data-row clearfix not-selectable";

        var toRender = (
            <li className={ctrCls} key={"row-{0}".format(rowIndex)}>
                {columns}
            </li>
        );

        return toRender;
    },

    getColumnValue: function (rowData, columnConfig) {
        return (typeof columnConfig.renderer === "function") ? columnConfig.renderer(rowData) : rowData[columnConfig.key];
    },

    isClickable: function (rowData, columnConfig) {
        return (typeof columnConfig.isClickable === "function" && columnConfig.isClickable(rowData, columnConfig.key) === true);
    }
});
