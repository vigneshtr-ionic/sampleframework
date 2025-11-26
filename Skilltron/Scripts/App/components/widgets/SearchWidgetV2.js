Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.SearchWidgetV2 = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.RequestChangeMixin],

    cellLoadingIndicatorValue: "~!",

    propTypes: {
        title: React.PropTypes.any, // String or function returning a string
        ajaxOperation: React.PropTypes.object, // Should be supplied if rowsData is not
        onRecordSetRendered: React.PropTypes.func,
        identifierColumn: React.PropTypes.string.isRequired,
        excludeList: React.PropTypes.array,
        defaultSelectedList: React.PropTypes.array,
        markDefaultSelectionAsReadonly: React.PropTypes.bool,
        ctrCls: React.PropTypes.string,
        columns: React.PropTypes.array,
        rowsData: React.PropTypes.array, // Should be supplied if ajaxOperation is not
        proceedButtonLabel: React.PropTypes.any, // String or function returning a string
        onCancel: React.PropTypes.func,
        onProcessSelection: React.PropTypes.func,
        nonSelectable: React.PropTypes.bool, // Whether a checkbox needs to be rendered for all rows
        editable: React.PropTypes.bool,
        onEdit: React.PropTypes.func,
        deletable: React.PropTypes.any, // This can be boolean or function
        onDelete: React.PropTypes.func,
        onRowChecked: React.PropTypes.func,
        searchable: React.PropTypes.bool,
        hideBottomButtons: React.PropTypes.bool,
        sortColumn: React.PropTypes.string,
        sortOrder: React.PropTypes.string,
        allowMultiSelect: React.PropTypes.bool,
        needHorizontalScroll: React.PropTypes.bool,
        useDefaultScroll: React.PropTypes.bool,
        includeUseButttonInMyChildren: React.PropTypes.bool,
        onRowSelection: React.PropTypes.func,
        allowMultiDelete: React.PropTypes.bool,
        proceedButtonIconCls: React.PropTypes.string,
        pageSize: React.PropTypes.number,
        isPagingNeeded: React.PropTypes.bool,
        hasNextPage: React.PropTypes.bool,
        serverSidePaging: React.PropTypes.bool,
        loadMore: React.PropTypes.func,
        totalCount: React.PropTypes.number,
        pageLoadingState: React.PropTypes.number,
        onPageIndexChange: React.PropTypes.func,
        currentPaginationIndex: React.PropTypes.number,
        isProcessing: React.PropTypes.bool,
        onSortChange: React.PropTypes.func,
        onFilterChange: React.PropTypes.func,
        onFetchAllRecordsForSelection: React.PropTypes.func,
        onClearAllSelection: React.PropTypes.func,
        displayTime: React.PropTypes.bool,
        toShowRecordCount: React.PropTypes.bool,
        isRecordLoading: React.PropTypes.bool,
        disableAllRecordsSelection: React.PropTypes.bool,
        disableSelectOnRowClick: React.PropTypes.bool,
        disableRowClickForDisabledRow: React.PropTypes.bool,
        isCheckBoxdisabled: React.PropTypes.bool,
        emptyDataMessage: React.PropTypes.string,
        getAdditionalBtns: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            title: "",
            onRecordSetRendered: null,
            excludeList: [],
            defaultSelectedList: [],
            columns: [],
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onProcessSelection: Utils.emptyFn,
            nonSelectable: false,
            editable: false,
            onEdit: Utils.emptyFn,
            deletable: false,
            onDelete: Utils.emptyFn,
            searchable: true,
            hideBottomButtons: false,
            allowMultiSelect: true,
            needHorizontalScroll: false,
            useDefaultScroll: false,
            includeUseButttonInMyChildren: false,
            onRowSelection: Utils.emptyFn,
            allowMultiDelete: false,
            proceedButtonIconCls: "icon-learner",
            pageSize: 50, // Changed 100 to 50 for performance considerations
            totalCount: 0,
            isPagingNeeded: false,
            serverSidePaging: false,
            hasNextPage: false,
            loadMore: Utils.emptyFn,
            pagingType: Skilltron.model.PagingType.LOAD_MORE,
            onPageIndexChange: Utils.emptyFn,
            currentPaginationIndex: 1,
            isProcessing: false,
            onSortChange: Utils.emptyFn,
            onFilterChange: Utils.emptyFn,
            onFetchAllRecordsForSelection: Utils.emptyFn,
            onClearAllSelection: Utils.emptyFn,
            displayTime: true,
            toShowRecordCount: false,
            isRecordLoading: false,
            disableAllRecordsSelection: false,
            disableSelectOnRowClick: false,
            disableRowClickForDisabledRow: true,
            isCheckBoxdisabled: false,
            emptyDataMessage: "",
            getAdditionalBtns: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return this.augmentWithSearchAndFilterInputs({
            allRowsSelected: false,
            rows: [],
            selectedRowIds: [].concat(this.props.defaultSelectedList) || [],
            rowIdsMarkedForRemoval: [],
            rowIdsBeingRemoved: [],
            sortColumn: this.props.sortColumn || '',
            sortOrder: this.props.sortOrder || Skilltron.model.SortOrder.ASC,
            isDeleteConfirmationShown: false,
            loadedRecordsCount: this.props.pageSize,
            currentRowNumber:null,
            currentPaginationIndex: this.props.currentPaginationIndex,
        });
    },

    prepareAndRenderRows: function (propsData) {
        var parseAndAssignRows = function (results) {
            var rows = [];
            results.forEach(function (result) {
                rows.push({
                    identifier: parseInt(result[this.props.identifierColumn]),
                    data: result
                });
            }, this);
            this.setState(this.populateFilterValues({
                loadingState: rows.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                rows: rows
            }), function () {
                this.checkAndTriggerRecordSetRenderedHandle();
            });
        };

        if (propsData.rowsData) {
            parseAndAssignRows.call(this, propsData.rowsData);
        } else if (this.props.ajaxOperation) {
            var me = this;
            propsData.ajaxOperation.callback = function (data) {
                var results = JSON.parse(data);
                parseAndAssignRows.call(me, results);
            };
            propsData.ajaxOperation.submitRequest();
        }
        if(propsData.currentPaginationIndex!==this.state.currentPaginationIndex){
            this.setState({
                currentPaginationIndex:propsData.currentPaginationIndex
            });
        }

    },

    getPaginationIndex: function () {
        if(this.isProcessing()) { return; }
        var pageCount = Math.ceil(this.props.totalCount / this.props.pageSize);
        var paginatorIndices = [];

        if (pageCount < 10) {
            for (var x = 1; x <= pageCount; x++) {
                paginatorIndices.push(<div onClick={this.updatePageIndex.bind(null, x)}
                                           className={"paginator-cell {0}".format(this.state.currentPaginationIndex === x ? 'active' : '')}
                                           key={'paginator-cell-{0}'.format(x)}>{x}</div>)
            }
        } else {
            for (var x = 1; x <= pageCount; x++) {
                var paginationCell = (<div onClick={this.updatePageIndex.bind(null, x)}
                                           className={"paginator-cell {0}".format(this.state.currentPaginationIndex === x ? 'active' : '')}
                                           key={'paginator-cell-{0}'.format(x)}>{x}</div>);
                if (x < 4 || x > pageCount - 3 || x === (this.state.currentPaginationIndex - 1) || x === (this.state.currentPaginationIndex + 1)) {
                    paginatorIndices.push(paginationCell)
                } else if (x === 4 || x === pageCount - 3) {
                    if (x === this.state.currentPaginationIndex) {
                        paginatorIndices.push(paginationCell)
                    } else {
                        paginatorIndices.push(<div
                            className={"{0}".format((this.state.currentPaginationIndex > 4 && this.state.currentPaginationIndex < pageCount - 3) ? 'pagination-minimize' : '')}
                            key={'paginator-cell-{0}'.format(x)}>{'...'}</div>)
                    }
                } else if (x >= 4 && x === this.state.currentPaginationIndex) {
                    paginatorIndices.push(paginationCell)
                }
            }
        }


        var renderUI = (
            <div className="paginator-ctr">
                <div onClick={this.updatePageIndex.bind(null, this.state.currentPaginationIndex - 1)}
                     className={"paginator-btns {0}".format(this.state.currentPaginationIndex <= 1 ? 'disabled' : '')}>{'<<'}</div>
                {paginatorIndices}
                <div onClick={this.updatePageIndex.bind(null, this.state.currentPaginationIndex + 1)}
                     className={"paginator-btns {0}".format(this.state.currentPaginationIndex >= pageCount ? 'disabled' : '')}>{'>>'}</div>
            </div>
        );

        return pageCount === 1 || this.state.rows.length === 0 ? null : renderUI;
    },

    updatePageIndex: function(index){
        if (!this.isProcessing() && (1 <= index) && (index <= Math.ceil(this.props.totalCount / this.props.pageSize))) {
            this.setState({
                currentPaginationIndex: index
            });
            this.props.onPageIndexChange(index);
        }
    },

    isProcessing: function(){
        return this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            || this.state.isProcessing === true;
    },

    componentDidMount: function () {
        this.prepareAndRenderRows(this.props);
    },

    componentWillReceiveProps: function (nextProps) {
        //assumption is that identifier column props remains same
        //and not changed in between
        var idKey = this.props.identifierColumn;
        var getKey = function(d){return d[idKey]};
        var oldData = (this.props.rowsData || []).map(getKey).join('_');
        var newData = (nextProps.rowsData || []).map(getKey).join('_');

        if (oldData != newData) {
            // update rows
            this.prepareAndRenderRows(nextProps);
        }
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("widgets.searchWidget.fetchInProgress");
        return this.getCenteredMessageDisplay(
            this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", message, true);
    },

    showEmptyData: function () {
        var ctrCls = this.props.ctrCls ||
            "col-xs-12 col-md-offset-1 col-md-10 col-lg-offset-2 col-lg-8 v-span-viewport-below-top-bar";
        return (
            <div className={ctrCls + " search-widget"}>
                <div className="text-center widget-title">{S.getLocaleText("widgets.searchWidget.title")}</div>
                {this.props.isProcessing ? this.getPartialLoadingMask() : ""}
                {this.props.getAdditionalBtns()}
                <Scrollbars
                    className={"widget-grid-ctr empty-data "}>
                    <div className="header-and-filters-ctr">
                        {this.getHeaderRow()}
                        <div className="widget-grid">
                            <div className="text-center empty-content">{this.props.emptyDataMessage || S.getLocaleText("widgets.searchWidget.emptyMessage")}</div>
                        </div>
                    </div>
                </Scrollbars>
                 <div className="text-center buttons-ctr">
                    {this.props.hideBottomButtons ? "": this.getButtons()}
                    {this.props.children}
                </div>
			</div>
        );
    },

    getButtons: function() {
        var buttons=(<AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button cancel-btn"
                       buttonIconCls="icon-close-delete"
                       key={1} clickHandler={this.props.onCancel}/>);
        return buttons;
    },

    showData: function () {
        var rowsToShow = [],
            filteredRows = this.getSortedRows(this.getFilteredRows());
        filteredRows.forEach(function (rowInfo, i) {
            if (this.props.isPagingNeeded) {
                if ((i < this.state.loadedRecordsCount)) {
                    rowsToShow.push(this.getSingleRow(rowInfo));
                }
            } else {
                rowsToShow.push(this.getSingleRow(rowInfo));
            }
        }, this);
        var title = S.getLocaleText("widgets.searchWidget.title");
        if (typeof this.props.title === "function") {
            title = this.props.title(this.state.rows.length);
        } else if (typeof this.props.title === "string" && this.props.title) {
            title = this.props.title;
        }
        return this.wrapContentInsideGrid(title, rowsToShow, this.props.searchable, filteredRows.length);
    },

    wrapContentInsideGrid: function (title, content, includeSearchAndFilterRow, totalNumberOfRecords) {
        var extraButtons = [], toIncludeUseButton = false;
        var loadMoreButton="",recordCountMsg="";
        if (this.props.children && this.props.children.length > 0) {
            toIncludeUseButton = this.props.includeUseButttonInMyChildren;
        } else {
            toIncludeUseButton = true;
        }
        if (toIncludeUseButton) {
            var useButtonLabel = S.getLocaleText("widgets.searchWidget.selectLabel"); // "Use";
            if (typeof this.props.proceedButtonLabel === "function") {
                useButtonLabel = this.props.proceedButtonLabel(this.state.selectedRowIds.length);
            } else if (typeof this.props.proceedButtonLabel === "string") {
                useButtonLabel = this.props.proceedButtonLabel;
            }
            extraButtons.push(
                <AppButton buttonLabel={useButtonLabel} buttonCls="action use-btn"
                           buttonIconCls={this.props.proceedButtonIconCls}
                           key={2} clickHandler={this.proceedWithSelection}
                           disabled={this.state.selectedRowIds.length === 0}/>);
        }
        if (this.props.allowMultiDelete) {
            var deleteButtonLabel = S.getLocaleText("common.delete");
            if (typeof this.props.deleteButtonLabel === "function") {
                deleteButtonLabel = this.props.deleteButtonLabel(this.state.selectedRowIds.length);
            } else if (typeof this.props.deleteButtonLabel === "string") {
                deleteButtonLabel = this.props.deleteButtonLabel;
            }

            extraButtons.push(
                <AppButton buttonLabel={deleteButtonLabel}
                           buttonIconCls="icon-trash" buttonCls="secondary-button delete-btn"
                           key={3} clickHandler={this.deleteHandler}
                           disabled={this.state.selectedRowIds.length === 0}/>);
        }

        if (this.props.isPagingNeeded) {
            if (totalNumberOfRecords > this.state.loadedRecordsCount) {
                title = S.getLocaleText("widgets.searchWidget.showingRecordsWithRowsLabel").format(content.length, totalNumberOfRecords);
                // extraButtons.push(
                //     <AppButton buttonLabel={"Load more.."}
                //                buttonIconCls="icon-reupload" buttonCls=""
                //                key={4} clickHandler={this.loadMore}/>);
                if(this.props.toShowRecordCount){
                    recordCountMsg = <div className="record-count-msg">{title}</div>
                }
                if(this.props.showBottomToast){
                    loadMoreButton= (
                        <div className="bottomToast-loadMore-container">
                            <div className="completion-ration-alert">
                                <AppIcon iconCls="icon-alert"/>
                                <div className="completion-ration-alert-text">{this.props.bottomToastContent}</div>
                            </div>
                        <AppButton buttonLabel={"widgets.searchWidget.loadMoreButtonLabel"}
                                   buttonIconCls="icon-reupload" buttonCls=""
                                   key={4} clickHandler={this.loadMore}/></div>);
                }
                else{
                    loadMoreButton= (
                        <AppButton buttonLabel={"widgets.searchWidget.loadMoreButtonLabel"}
                                   buttonIconCls="icon-reupload" buttonCls=""
                                   key={4} clickHandler={this.loadMore}/>);
                }

            } else {
                title = S.getLocaleText("widgets.searchWidget.showingRecordsLabel").format(content.length);
            }
        }

        if (this.props.serverSidePaging) {
            if (this.state.rows.length > totalNumberOfRecords) {
                title = S.getLocaleText("widgets.searchWidget.showingRecordsWithRowsLabel").format(content.length, this.state.rows.length);
            } else {
                title = S.getLocaleText("widgets.searchWidget.showingRecordsWithRowsLabel").format(content.length, this.props.totalCount);
            }

            if (this.props.pageLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
                // extraButtons.push(
                //     <AppButton buttonLabel={"Load more.."}
                //                buttonIconCls="icon-reupload" buttonCls="load-more-btn" disabled={this.props.hasNextPage}
                //                key={5} clickHandler={this.props.loadMore}/>);
                loadMoreButton=(
                        <AppButton buttonLabel={"widgets.searchWidget.loadMoreButtonLabel"}
                                   buttonIconCls="icon-reupload" buttonCls="load-more-btn" disabled={this.props.hasNextPage}
                                   key={5} clickHandler={this.serverSideLoadMore}/>);

            } else {
                // extraButtons.push(<div key={6} className="loading-spinner"/>);
                loadMoreButton=<div className="loading-spinner"/>;
            }
        }

        if(this.props.pagingType == Skilltron.model.PagingType.NUMBERED && this.props.isPagingNeeded){
            var selectedRecords = this.props.nonSelectable ? ""
                : (<div>
                        {S.getLocaleText("widgets.searchWidget.selectedRecordLabel").format(this.state.selectedRowIds.length)}{this.state.selectedRowIds.length === 0 ? null : <span className="clear-selection" onClick={this.clearSelection}>{S.getLocaleText("common.clear")}</span>}
                   </div>);
            loadMoreButton =(
                <div className="numbered-pagination-ctr">
                    {this.getPaginationIndex()}
                    {this.props.showBottomToast && <div className="completion-ration-alert">
                        <AppIcon iconCls="icon-alert"/>
                    <   div className="completion-ration-alert-text">{this.props.bottomToastContent}</div>
                    </div>}
                    <div className={"pagination-count-ctr" + (this.props.showBottomToast ? " pagination-count-ctr-margin": "")}>
                        {selectedRecords}
                        <div>{S.getLocaleText("widgets.searchWidget.showingRecordWithPageSizeLabel").format((this.props.pageSize * (this.state.currentPaginationIndex - 1) + 1), (this.props.pageSize * (this.state.currentPaginationIndex - 1) + this.state.rows.length), this.props.totalCount)}</div>
                    </div>
                </div>);
            ;
        }


        var ctrCls = this.props.ctrCls ||
            "col-xs-12 col-md-offset-1 col-md-10 col-lg-offset-2 col-lg-8 v-span-viewport-below-top-bar";

        var ScrollContainer = this.props.useDefaultScroll ? "div" : Scrollbars;
        var widgetContent = (
            <ScrollContainer className={"widget-grid-ctr " + (this.props.hideBottomButtons ? "no-bottom-buttons" : "")}>
                <div className="header-and-filters-ctr">
                    {this.getHeaderRow()}
                    {includeSearchAndFilterRow ? this.getSearchAndFilterRow() : ""}
                </div>
                {this.getSelectAllRecordsUI()}
                <div className="widget-grid">
                    {content}
                    {this.props.isRecordLoading && <SkilltronUI.util.LoadingMore/>}
                </div>
            </ScrollContainer>);
        if (this.props.needHorizontalScroll) {
            widgetContent = <div className="widget-scroll-container">{widgetContent}</div>;
        }
        var hideButtonsCls="";
        if(this.props.hideBottomButtons && !this.props.children && !loadMoreButton){
            hideButtonsCls="hidden";
        }
        return (
            <div className={ctrCls + " search-widget"}>
                <div className="text-center widget-title">{title}</div>
                {this.props.getAdditionalBtns()}
                {this.showDeleteConfirmation()}
                {this.props.isProcessing ? this.getPartialLoadingMask() : ""}
                {widgetContent}
                <div className={"text-center buttons-ctr {0}".format(hideButtonsCls)}>
                    {recordCountMsg}
                    {loadMoreButton}
                    {this.props.showBottomToast && loadMoreButton === "" &&
                                        <div className="completion-ration-alert">
                                        <AppIcon iconCls="icon-alert"/>
                                        <div className="completion-ration-alert-text">{this.props.bottomToastContent}</div>
                                        </div>}
                    {this.props.hideBottomButtons ? "" : this.getButtons()}
                    {this.props.hideBottomButtons ? "" : extraButtons}
                    {this.props.children}
                </div>

            </div>);
    },

    getPartialLoadingMask: function(){
        return (
            <div className="rendering-rows-ctr">
                <div className="animated-spinner-2"/>
                <div>{S.getLocaleText("widgets.searchWidget.processingRequestLabel")}</div>
            </div>
        );
    },

    loadMore: function () {
        this.setState({
            loadedRecordsCount: (this.state.loadedRecordsCount + this.props.pageSize)
        }, function () {
            this.checkAndTriggerRecordSetRenderedHandle();
        });
    },

    serverSideLoadMore: function () {
        this.setState({
            loadedRecordsCount: (this.state.loadedRecordsCount + this.props.pageSize)
        },function () {
            this.props.loadMore();
        });
    },

    getSelectAllRecordsUI: function(){
        if(!this.props.serverSidePaging || this.props.pagingType !== Skilltron.model.PagingType.NUMBERED || this.props.disableAllRecordsSelection)
        {
            return;
        }
        var msg;
        var allRowsSelected = this.props.totalCount === this.state.selectedRowIds.length;
        var isOnlyCurrentPageSelected = this.state.rows.length === this.state.selectedRowIds.length;
        if ( allRowsSelected ) {
            msg = S.getLocaleText("widgets.userSelectionWidget.allUsersSelected",true,this.state.selectedRowIds.length).format(this.props.totalCount);
        }
        else if (isOnlyCurrentPageSelected ) {
            msg = S.getLocaleText("widgets.userSelectionWidget.currentPageSelectedUser",true,this.state.selectedRowIds.length).format(this.state.selectedRowIds.length);
        }
        else {
            msg = S.getLocaleText("widgets.userSelectionWidget.multipleUsers").format(this.state.selectedRowIds.length);
        }
        var selectedAllPopup =  (<div className="all-selected-rows-ctr">
            <span className="message-text">{msg}</span>
            <span className="clickable" onClick={!allRowsSelected ? this.getAllRecordsForSelection : this.clearSelection}>{allRowsSelected ? S.getLocaleText("widgets.searchWidget.clearSelectionLabel") : S.getLocaleText("widgets.searchWidget.selectAllUsersLabel").format(this.props.totalCount)}</span>
        </div>);

        if (this.state.selectedRowIds.length === 0 || this.props.totalCount === 0) {
            return null;
        }
        else if (this.isRowListSubsetOfSelectedRowIds() || allRowsSelected) {
            return selectedAllPopup;
        }
        else {
            return null;
        }

    },

    getAllRecordsForSelection: function(){
        var me = this;
        this.props.onFetchAllRecordsForSelection(function(rowIds, resetSelectedRecords = false){
            if(resetSelectedRecords){
                var selectedRowIds = rowIds;
            }else{
                var selectedRowIds = me.state.selectedRowIds.concat(rowIds || []).reduce(function(r, id){
                    if(r.indexOf(id) === -1){
                        r.push(id);
                    }
                    return r;
                }, []);
            }
            me.setState({
                selectedRowIds: selectedRowIds,
                allRowsSelected: true
            });
        });
    },

    isRowListSubsetOfSelectedRowIds: function(){
        var isSubset = true;
        this.state.rows.forEach(function(row){
            var isRowPresent = this.state.selectedRowIds.find(function(rowId){
                return rowId === row.identifier
            });
            if(!isRowPresent){
                isSubset = false;
            }
        }, this);
        return isSubset;
    },

    showDeleteConfirmation: function () {
        if (this.state.isDeleteConfirmationShown) {
            var selectedRows = this.state.rows.filter(function (rowInfo) {
                return this.state.selectedRowIds.contains(rowInfo.identifier);
            }, this);

            return (<SkilltronUI.util.LocalizedOverlay>
                <div className="multi-delete-confirmation">
                    <div className="confirmation-text">
                        {selectedRows.length === 1 ?
                            S.getLocaleText("widgets.searchWidget.deleteMultipleEntryConfirmation") :
                            S.getLocaleText("widgets.searchWidget.deleteMultipleEntryConfirmationPlural")
                        }
                    </div>
                    <AppButton buttonIconCls="icon-okay" buttonLabel="common.yesButton"
                               buttonCls="action" clickHandler={this.proceedToDeleteSelectedRows}/>
                    <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.noButton"
                               buttonCls="secondary-button" clickHandler={this.cancelDeleteHandler}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>)
        }
        return "";
    },

    getFilteredRows: function () {
        var filteredRows = this.state.rows.filter(function (rowInfo) {

            var toInclude = true, columnConfig;
            for (var i = 0; i < this.props.columns.length; i++) {
                columnConfig = this.props.columns[i];
                var columnValue = this.getColumnValue(rowInfo.data, columnConfig); // rowInfo.data[columnConfig.key];
                if (columnConfig.searchable) {
                    // If this column is searchable, check if the search string matches the column value
                    var searchString = this.state["searchInput_{0}".format(columnConfig.key)];
                    if (searchString && searchString.length > 0) {
                        toInclude = columnValue.toLowerCase().indexOf(searchString.toLowerCase()) !== -1;
                    } else {
                        toInclude = true;
                    }
                } else if (columnConfig.filterable) {
                    // If this column is filterable, check if the filtered value matches the column value
                    var filterValue = this.state["filterValue_{0}".format(columnConfig.key)].label;
                    if (typeof filterValue !== "undefined" && filterValue.toLowerCase() !== "all") {
                        toInclude = filterValue === columnValue;
                    } else {
                        toInclude = true;
                    }
                }
                if (!toInclude) {
                    break;
                }
            }
            return toInclude;
        }, this);

        return filteredRows;
    },

    getSortedRows: function (rowsData) {
        var me = this, sortColumnConfig;
        if (this.props.serverSideSorting && this.props.totalCount > this.state.rows.length) {
            return rowsData;
        }
        if (this.state.sortColumn !== "") {
            var sortColumn = this.state.sortColumn;
            var sortOrder = this.state.sortOrder;
            var sortColumnType = "string";
            for (var i = 0; i < this.props.columns.length; i++) {
                if (this.props.columns[i].key == sortColumn) {
                    if (this.props.columns[i].type === Skilltron.model.ColumnType.COMPLETION_INDICATOR) {
                        sortColumnConfig = this.props.columns[i];
                    }
                    sortColumnType = this.props.columns[i].type;
                    break;
                }
            }

            var getValueForSortColumn = function (rowData) {
                var value = rowData.data[sortColumn];
                switch (sortColumnType) {
                    case Skilltron.model.ColumnType.STRING:
                        return value == undefined ? '' : value.toUpperCase();
                    case Skilltron.model.ColumnType.DATE:
                        var getDate = (value === 0 || value === null) ? 0 : value.replace(/nd|th|st|rd/g, ''); // this approach is to be changed later
                        var dateValue = new Date(Date.parse(getDate));
                        return value == undefined ? '' : dateValue;
                    case Skilltron.model.ColumnType.COMPLETION_INDICATOR:
                        var dateValue;
                        switch (me.getCompletionIndicatorColorCls(rowData, sortColumnConfig)) {
                            case "not-started":
                                dateValue = 0;
                                break;
                            case "in-progress":
                                dateValue = 1;
                                break;
                            default:
                                dateValue = (value == undefined || value === null || value === 0 || value === "" || value === "-") ? 0 : new Date(Date.parse(value));
                                break;
                        }
                        return dateValue;
                    case Skilltron.model.ColumnType.NUMBER:
                    case Skilltron.model.ColumnType.VISUAL_NUMBER:
                        return (value == undefined || value == '-') ? 0 : parseInt(rowData.data[sortColumn]);
                }
            };

            rowsData.sort(function (row1Data, row2Data) {
                var firstValue = '';
                var nextValue = '';

                if (sortOrder == Skilltron.model.SortOrder.ASC) {
                    firstValue = getValueForSortColumn(row1Data);
                    nextValue = getValueForSortColumn(row2Data);
                } else {
                    firstValue = getValueForSortColumn(row2Data);
                    nextValue = getValueForSortColumn(row1Data);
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

    getMockData: function () {
        var dataRows = [];
        for (var i = 0; i < 20; i++) {
            dataRows.push({
                identifier: i + 1,
                data: {
                    userFullName: "Learner " + (i + 1),
                    department: i % 4 === 0 ? "Human Resources" : "Engineering Services",
                    designation: i % 3 === 0 ? "Project Manager" : "UI Developer",
                    location: i % 2 === 0 ? "Chennai" : "Bangalore"
                }
            });
        }
        return dataRows;
    },

    getColumnValue: function (rowData, columnConfig) {
        var columnValue = (typeof columnConfig.renderer === "function") ? columnConfig.renderer(rowData, columnConfig.key)
            : rowData[columnConfig.key];
        if (columnConfig.type === Skilltron.model.ColumnType.VISUAL_NUMBER || columnConfig.type === Skilltron.model.ColumnType.COMPLETION_INDICATOR) {
            columnValue = rowData[columnConfig.key];
        }
        return (columnValue !== null) ? columnValue : "";
    },

    getCompletionIndicatorColorCls: function (rowData, columnConfig) {
        var colorCls;
        if (typeof columnConfig.assessCompletionStatus === "function") {
            var completionStatus = columnConfig.assessCompletionStatus(rowData.data);
            switch (completionStatus) {
                case 1:
                    colorCls = "completed";
                    break;
                case -1:
                    colorCls = "in-progress";
                    break;
                case 0:
                    colorCls = "not-started";
                    break;
                default:
                    colorCls = "completed";
                    break;
            }
        } else {
            throw "assessCompletionStatus config handler not set for column " + columnConfig.key;
        }
        return colorCls;
    },

    getMaxValueOfColumn: function (data, columnConfig) {
        var values = data.map(function (rowData) {
            return rowData.data;
        });
        var columnValues = values.map(function (rowData) {
            return parseInt(rowData[columnConfig.key]);
        });
        return Math.maxOfArray(columnValues);
    },

    augmentWithSearchAndFilterInputs: function (object) {
        this.props.columns.forEach(function (columnConfig) {
            if (columnConfig.searchable) {
                object["searchInput_{0}".format(columnConfig.key)] = "";
            } else if (columnConfig.filterable) {
                object["filterValues_{0}".format(columnConfig.key)] = [];
                object["filterValue_{0}".format(columnConfig.key)] = "";
            }
        });
        return object;
    },

    // This method is used to populate the filterable values applicable for each filterable column in the grid
    populateFilterValues: function (object) {
        if (!object || !object.rows || object.rows.length === 0) {
            return object;
        }

        // Method to return a unique list of items from an array, by using an object as hash
        var getUniqueList = function (values) {
            var arrayItems = {}, unique = [], value;
            for (var i = 0; i < values.length; i++) {
                value = values[i] ? values[i] : S.getLocaleText("widgets.searchWidget.emptyValue");
                if (!arrayItems[value]) {
                    arrayItems[value] = true;
                    unique.push(value);
                }
            }
            return unique;
        };

        // Iterate through all filterable columns and set their filterable values
        this.props.columns.forEach(function (columnConfig) {
            if (columnConfig.filterable) {
                var allColumnValues = object.rows.map(function (row) {
                    return this.getColumnValue(row.data, columnConfig);
                }, this);
                object["filterValues_{0}".format(columnConfig.key)] = getUniqueList(allColumnValues);
            }
        }, this);
        return object;
    },

    allRowsSelected: function(){
        var me = this;
        var rowIdsInPage = this.state.rows.map(function(r){ return r.identifier});
        var selectedRowsIdsInPage = rowIdsInPage.filter(function(id){
            return me.state.selectedRowIds.indexOf(id) > -1;
        })
        return selectedRowsIdsInPage.length > 0 && selectedRowsIdsInPage.length === rowIdsInPage.length;
    },

    getHeaderRow: function () {
        var columns = [];

        if (!this.props.nonSelectable) {
            columns.push(
                <div className="col-xs-1 row-item checkbox-item" key="header-col-0">
                    <SkilltronUI.util.Checkbox checked={this.allRowsSelected()}
                                               disabled={!this.props.allowMultiSelect || this.props.isCheckBoxdisabled}
                                               onCheckboxChange={this.toggleAllRowsSelection}/>
                </div>);
        }
        this.props.columns.forEach(function (columnCfg, i) {
            // if (columnCfg.sortable) {

            // To enable sort by default for all columns

            var sortorder = this.state.sortOrder == Skilltron.model.SortOrder.ASC ? Skilltron.model.SortOrder.DESC : Skilltron.model.SortOrder.ASC;
            var ctrCls = this.state.sortColumn == columnCfg.key ? "sort-{0}".format(this.state.sortOrder) : "sort-asc-disabled";
            var columnCls;
            switch (columnCfg.type) {
                case Skilltron.model.ColumnType.STRING:
                    columnCls = "string-column";
                    break;
                case Skilltron.model.ColumnType.NUMBER:
                    columnCls = "number-column";
                    break;
                case Skilltron.model.ColumnType.VISUAL_NUMBER:
                    columnCls = "visual-number-column";
                    break;
                case Skilltron.model.ColumnType.COMPLETION_INDICATOR:
                    columnCls = "completion-status";
                    break;
                default:
                    columnCls = "string-column";
                    break;
            }
            columns.push(
                <div className={columnCfg.cls + " row-item {0}".format(columnCls)} key={"header-col-{0}".format(i + 1)}>
                    <div className="header-text"
                         onClick={(columnCfg.name === "") ? Utils.emptyFn : this.changeSortOrder.bind(this, columnCfg, sortorder)}>
                        <div className="sortable-header-text" title={columnCfg.name}>
                            {columnCfg.name}
                        </div>
                        {columnCfg.rowInfoText != null && (<div className = "row-info-container">
                            <SkilltronUI.util.Tooltip message={columnCfg.rowInfoText} position={"left"} ctrCls={`row-info-tooltip ${columnCfg.key}`}>
                                <AppIcon iconCls="info-new-icon" isNewIcon = {false} ctrCls={"row-info-icon"}/>
                            </SkilltronUI.util.Tooltip>
                        </div>)}
                        {(columnCfg.name === "" || !columnCfg.sortable) ? null
                            : (<div className="sortable-icon">
                                <AppIcon iconCls="icon-join" ctrCls={ctrCls}/>
                            </div>)}
                    </div>
                </div>
            );
            // } else {
            //     columns.push(
            //         <div className={columnCfg.cls + " row-item"} key={"header-col-{0}".format(i + 1)}>
            //             {columnCfg.name}
            //         </div>
            //     );
            // }
        }, this);

        var keyNo = this.props.columns.length + 1;
        var moreBtnCount = 0;
        if (this.props.editable) {
            columns.push(
                <div className="col-xs-1 row-item" key={"header-col-{0}".format(keyNo)}></div>
            );
            keyNo++;
            moreBtnCount++;
        }
        if (this.isConditionalDeleteEnabled() && !this.props.allowMultiDelete) {
            columns.push(
                <div className="col-xs-1 row-item" key={"header-col-{0}".format(keyNo)}></div>
            );
            moreBtnCount++;
        }

        if(moreBtnCount>0) {
            columns.unshift(<div className="more-button-hdr-ctr" > <AppIcon ctrCls="more-button-icon" iconCls="icon-more"/></div>);
        }
        return (
            <div className="header-row" key="headerRow">
                {columns}
            </div>);
    },

    getSearchAndFilterRow: function () {
        var columns = [];
        if (!this.props.nonSelectable) {
            columns.push(
                <div className="col-xs-1 row-item checkbox-item" key="search-and-filter-col-0">
                    <AppIcon cltrCls="search-and-filter-icon" iconCls="icon-filter-search"/>
                </div>);
        }
        this.props.columns.forEach(function (columnCfg, i) {
            var toRender, keyValue = "search-and-filter-col-{0}".format(i + 1);

            var columnCls = columnCfg.type === 1 ? "number-column" : "string-column";

            if (columnCfg.searchable) {
                var searchInputState = "searchInput_{0}".format(columnCfg.key);
                toRender = (
                    <div className={columnCfg.cls + " row-item {0}".format(columnCls)} key={keyValue}>
                        <input type="text" value={this.state[searchInputState]}
                               onChange={this.requestChange(searchInputState)}
                               onBlur={this.signalSearchInputInteractionCompletion}
                               title={S.getLocaleText("widgets.searchWidget.searchableText").format(columnCfg.name)}
                               placeholder={S.getLocaleText("widgets.searchWidget.searchableText").format(columnCfg.name)}/>
                    </div>);
            } else if (columnCfg.filterable) {
                var dropdownItems = [S.getLocaleText("common.all")].concat(this.state["filterValues_{0}".format(columnCfg.key)]);
                toRender = (
                    <div className={columnCfg.cls + " row-item {0}".format(columnCls)} key={keyValue}>
                        <SkilltronUI.util.Dropdown items={dropdownItems} onSelect={this.selectFilterValue}
                                                   data={columnCfg}/>
                    </div>);
            } else {
                toRender = <div className={columnCfg.cls + " row-item {0}".format(columnCls)} key={keyValue}></div>;
            }
            columns.push(toRender);
        }, this);

        var keyNo = this.props.columns.length + 1;
        if (this.props.editable) {
            columns.push(
                <div className="col-xs-1 row-item" key={"search-and-filter-col-{0}".format(keyNo)}></div>
            );
            keyNo++;
        }
        if (this.isConditionalDeleteEnabled() && !this.props.allowMultiDelete) {
            columns.push(
                <div className="col-xs-1 row-item" key={"search-and-filter-col-{0}".format(keyNo)}></div>
            );
        }

        return (
            <div className="search-and-filter-row" key="searchAndFilterRow">
                {columns}
            </div>);
    },

    getSingleRow: function (rowInfo) {
        var isSelected = this.state.selectedRowIds.contains(rowInfo.identifier);
        var canSelect = !(typeof rowInfo.data.isSelectable === "function") || rowInfo.data.isSelectable(rowInfo.data) === true,
            canSelect = canSelect && !this.state.rowIdsBeingRemoved.contains(rowInfo.identifier),
            toDisableRow = !canSelect || (this.props.defaultSelectedList.contains(rowInfo.identifier) &&
                this.props.markDefaultSelectionAsReadonly === true) || this.props.isCheckBoxdisabled ;

        var columns = [] , buttonCells = [];
         if (!this.props.nonSelectable) {
            columns.push(
                <div className="col-xs-1 row-item checkbox-item" key={"row-{0}-col-0".format(rowInfo.identifier)}>
                    <SkilltronUI.util.Checkbox checked={isSelected} data={rowInfo.identifier}
                                               disabled={toDisableRow}
                                               onCheckboxChange={this.toggleRowSelectionByCheckbox}/>
                </div>);
        }

        this.props.columns.forEach(function (columnCfg, i) {
            var value, columnValue = this.getColumnValue(rowInfo.data, columnCfg), columnTxt; // rowInfo.data[columnCfg.key];

            var columnCls = columnCfg.type === 1 ? "number-column" : "string-column";

            if (columnCfg.searchable) {
                // If this column is searchable, check if the search string matches the column value
                var searchString = this.state["searchInput_{0}".format(columnCfg.key)];
                if (searchString && searchString.length > 0) {
                    var parts = [], start = 0;

                    // Using a regex matching of the searched string within columnValue, to highlight the matches
                    columnValue.replace(new RegExp(searchString.toLowerCase(), "ig"), function (match, o, s) {
                        parts.push(s.substring(start, o));
                        parts.push(<b key={"b-{0}-{1}".format(i, o)}><i
                            key={"i-{0}-{1}".format(i, o)}>{match}</i></b>);
                        start = o + match.length;
                        return match;
                    });
                    parts.push(columnValue.substring(start));
                    value = parts;
                } else {
                    value = columnValue;
                }
            } else if (columnCfg.filterable) {
                // If this column is filterable, check if the filtered value matches the column value
                var filterValue = this.state["filterValue_{0}".format(columnCfg.key)];
                if (filterValue && filterValue.length > 0 && filterValue.toLowerCase() !== "all") {
                    value = <b><i>{columnValue}</i></b>;
                } else {
                    value = columnValue;
                }
            } else if (typeof columnCfg.renderer === "function") {
                value = columnValue;
            } else {
                value =
                    <span>{"{0}".format(columnValue === "" ? columnCfg.emptyText || S.getLocaleText("widgets.searchWidget.emptyValue") : columnValue)}</span>;
            }
            if (columnCfg.type === Skilltron.model.ColumnType.VISUAL_NUMBER) {
                columnCls = "visual-number-column";
                var maxValue = this.getMaxValueOfColumn(this.getSortedRows(this.getFilteredRows()), columnCfg);
                var percentage = maxValue === 0 ? 0 : (columnValue / maxValue) * 100;
                var fillStyle = {
                    width: "{0}%".format(columnValue < 0 ? 0 : Math.floor(percentage) === 0 ? 1 : percentage)
                };
                columnTxt = (columnValue === "-" || columnValue === "" || columnValue === 0 || columnValue === "0") ? "-" : (
                    <div className={"visual-render-container"}>
                        <div className={"visual-render-holder"}>
                            <div className={"visual-renderer"} style={fillStyle} />
                            <span>{columnValue}</span>
                        </div>
                    </div>);
            }
            else if (columnCfg.type === Skilltron.model.ColumnType.COMPLETION_INDICATOR) {
                columnCls = "completion-status";
                var colorCls = this.getCompletionIndicatorColorCls(rowInfo, columnCfg);
                var value;
                if(this.props.displayTime){
                    value = (columnValue === "" || columnValue === "-" || columnValue === 0 || columnValue === "0") ?
                    "" : moment(columnValue).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                } else if(!this.props.displayTime){
                    value = (columnValue === "" || columnValue === "-" || columnValue === 0 || columnValue === "0") ?
                    "" : moment(columnValue).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
                }
                columnTxt = (
                    <div className={"progress-indicator"}>
                        <span className={"color-indicator " + colorCls}>
                            <span className={"completion-value"}>
                                {value}
                            </span>
                        </span>
                    </div>);
            }
            else {
                columnTxt = (columnValue != "" && typeof columnValue != 'undefined' && columnValue != null) ? value : (columnCfg.emptyText || S.getLocaleText("widgets.searchWidget.emptyValue"));
            }
            var colCls = (columnValue != "" && typeof columnValue != 'undefined' && columnValue != null) ? "" : " greyout ";
            colCls += (value === this.cellLoadingIndicatorValue) ? " loading-view" : "";
            var canClick = this.isClickable(rowInfo.data, columnCfg);
            var title = columnCfg.toolTip ? {title: ((typeof columnCfg.toolTip).indexOf('function') !== -1 ? columnCfg.toolTip(rowInfo.data) : columnCfg.toolTip)} : {};
            columns.push(
                <div
                    className={columnCfg.cls + colCls + " row-item {0} {1}".format(canClick ? "clickable-item" : "", columnCls)}
                    {...title}
                    onClick={canClick ? columnCfg.onClick.bind(null, rowInfo.data, i) : Utils.emptyFn}
                    key={"row-{0}-col-{1}".format(rowInfo.identifier, i + 1)}>
                    {columnTxt}
                </div>
            );
        }, this);

        var keyNo = this.props.columns.length + 1, relativeCls = "";
        if (this.props.editable) {
            buttonCells.push(
                <div className="col-xs-1 row-item text-center editable"
                     key={"row-{0}-col-{1}".format(rowInfo.identifier, keyNo)}>
                    <AppButton buttonIconCls="icon-edit" clickHandler={this.onEdit} buttonData={rowInfo.data}
                               disabled={this.state.rowIdsBeingRemoved.contains(rowInfo.identifier)}/>
                </div>
            );
            keyNo++;
        }
        if (this.canDelete(rowInfo) && !this.props.allowMultiDelete) {
            var toRender;
            if (this.state.rowIdsBeingRemoved.contains(rowInfo.identifier)) {
                toRender = <div className="loading-spinner"/>
            } else if (rowInfo.deletionStatus) {
                toRender =
                    <div className="position-relative">
                        <AppIcon ctrCls="deletion-status-icon" iconCls="icon-alert"/>
                        <div className="app-tooltip">{rowInfo.deletionStatus}</div>
                    </div>;
            } else {
                toRender = <AppButton buttonIconCls="icon-trash" buttonCls="secondary-button deletion-icon" clickHandler={this.onDelete}
                                      buttonData={rowInfo.identifier}/>;
            }

            buttonCells.push(
                <div className="col-xs-1 row-item text-center deletable"
                     key={"row-{0}-col-{1}".format(rowInfo.identifier, keyNo)}>
                    {toRender}
                </div>
            );
            if (this.state.rowIdsMarkedForRemoval.contains(rowInfo.identifier)) {
                relativeCls = " position-relative ";
                columns.push(
                    <SkilltronUI.util.LocalizedOverlay key={"row-{0}-conf-{1}".format(rowInfo.identifier, keyNo)}>
                        <div className="delete-confirmation">
                            <div
                                className="confirmation-text">{S.getLocaleText("widgets.searchWidget.deleteEntryConfirmation")}</div>
                            <AppButton buttonIconCls="icon-okay" buttonLabel="common.yesButton"
                                       clickHandler={this.proceedWithDeletion}
                                       buttonData={rowInfo}/>
                            <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.noButton"
                                       buttonCls="negative-button" clickHandler={this.cancelDelete}
                                       buttonData={rowInfo.identifier}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>);
            }
        }

        var notSelectableReasonText = "";
        if (typeof rowInfo.data.notSelectableReason === "function") {
            notSelectableReasonText = rowInfo.data.notSelectableReason(rowInfo.data);
        }

        if(buttonCells.length !== 0){
            columns.unshift(<div className="more-button-ctr" onClick={this.showMoreButtons.bind(null,rowInfo.identifier)}><AppIcon ctrCls="more-button-icon" iconCls="icon-more"/></div>);
            var hoverButtons = (<div className={"hover-buttons-ctr"}>{buttonCells}</div>);
          columns.push(hoverButtons);
        }

        var toRender, ctrCls = "data-row {0}".format(this.state.currentRowNumber === rowInfo.identifier?" slide-in":"slide-out")+ relativeCls;
        if (isSelected) {
            ctrCls += " selected "
        }
        if (this.props.nonSelectable || toDisableRow) {
            ctrCls += " not-selectable "
        }
        const {disableRowClickForDisabledRow} = this.props;
        const onDisabledRowClick = disableRowClickForDisabledRow ? Utils.emptyFn : this.toggleRowSelectionByRow;
        if (notSelectableReasonText.length > 0) {
            ctrCls += " block-display ";
            toRender = (
                <div className={ctrCls} data-rowid={rowInfo.identifier}
                     onClick={toDisableRow ? onDisabledRowClick : this.toggleRowSelectionByRow}
                     key={"row-{0}".format(rowInfo.identifier)}>
                    <div className="columns">
                        {columns}
                    </div>
                    <div className="not-selectable-reason">
                        <AppIcon iconCls="icon-alert" ctrCls="not-selectable-icon"/>
                        <div className="not-selectable-reason-text">{notSelectableReasonText}</div>
                    </div>
                </div>);
        } else {
            toRender = (
                <div className={ctrCls} data-rowid={rowInfo.identifier}
                     onClick={(this.props.nonSelectable || toDisableRow) ? onDisabledRowClick : this.toggleRowSelectionByRow}
                     key={"row-{0}".format(rowInfo.identifier)}>
                    {columns}
                </div>);
        }

        return toRender;
    },

    canDelete: function (rowInfo) {
        if (typeof this.props.deletable === "function") {
            return this.props.deletable(rowInfo.data);
        } else {
            return this.props.deletable;
        }
    },

    isConditionalDeleteEnabled: function () {
        return (typeof this.props.deletable === "function") || this.props.deletable === true;
    },

    isClickable: function (rowData, columnConfig) {
        return (typeof columnConfig.isClickable === "function" && columnConfig.isClickable(rowData, columnConfig.key) === true);
    },

    onEdit: function (e, rowData) {
        e.stopPropagation();
        this.props.onEdit(rowData);
    },

    onDelete: function (e, rowIdentifier) {
        e.stopPropagation();

        // Remove rowIdentifier from this.state.rowIdsMarkedForRemoval
        var rowIdsMarkedForRemoval = this.state.rowIdsMarkedForRemoval;
        rowIdsMarkedForRemoval.push(rowIdentifier);
        this.setState({
            rowIdsMarkedForRemoval: rowIdsMarkedForRemoval
        });
    },

    deleteHandler: function (e) {
        this.setState({
            isDeleteConfirmationShown: true
        });

    },

    cancelDeleteHandler: function (e) {
        this.setState({
            isDeleteConfirmationShown: false
        });
    },

    proceedToDeleteSelectedRows: function (e) {
        var selectedRows = this.state.rows.filter(function (rowInfo) {
            return this.state.selectedRowIds.contains(rowInfo.identifier);
        }, this);
        this.setState({
            isDeleteConfirmationShown: false
        }, function () {
            this.props.onDelete(selectedRows);
        });
    },

    changeSortOrder: function (column, sortOrder) {
        if(typeof column.sortable !== "undefined" && !column.sortable){
            return;
        }
        this.setState({
            sortOrder: sortOrder,
            sortColumn: column.key
        });
        if(this.props.totalCount > this.state.rows.length){
            this.props.onSortChange(column, sortOrder);
        }
    },

    proceedWithDeletion: function (e, rowInfo) {
        e.stopPropagation();

        // Remove rowInfo.identifier from this.state.rowIdsMarkedForRemoval
        var rowIdsMarkedForRemoval = this.state.rowIdsMarkedForRemoval;
        var position = rowIdsMarkedForRemoval.indexOf(rowInfo.identifier);
        if (position > -1) {
            rowIdsMarkedForRemoval.splice(position, 1);
        }

        // And add rowInfo.identifier from this.state.rowIdsBeingRemoved
        var rowIdsBeingRemoved = this.state.rowIdsBeingRemoved;
        rowIdsBeingRemoved.push(rowInfo.identifier);
        this.setState({
            rowIdsMarkedForRemoval: rowIdsMarkedForRemoval,
            rowIdsBeingRemoved: rowIdsBeingRemoved
        }, function () {
            this.props.onDelete(rowInfo.data, function (failureMessage) {
                // Remove rowInfo.identifier from this.state.rowIdsBeingRemoved
                var rowIdsBeingRemoved = this.state.rowIdsBeingRemoved;
                var position = rowIdsBeingRemoved.indexOf(rowInfo.identifier);
                if (position > -1) {
                    rowIdsBeingRemoved.splice(position, 1);
                    rowInfo.deletionStatus = failureMessage;
                    this.setState({
                        rows: this.state.rows,
                        rowIdsBeingRemoved: rowIdsBeingRemoved
                    });
                }
            }.bind(this));
        });
    },

    cancelDelete: function (e, rowIdentifier) {
        e.stopPropagation();

        // Remove rowIdentifier from this.state.rowIdsMarkedForRemoval
        var rowIdsMarkedForRemoval = this.state.rowIdsMarkedForRemoval;
        var position = rowIdsMarkedForRemoval.indexOf(rowIdentifier);
        if (position > -1) {
            rowIdsMarkedForRemoval.splice(position, 1);
            this.setState({
                rowIdsMarkedForRemoval: rowIdsMarkedForRemoval
            });
        }
    },

    selectFilterValue: function (filteredValue, column) {
        var stateObject = {};
        filteredValue.label = (filteredValue.label === S.getLocaleText("widgets.searchWidget.emptyValue")) ? "" : filteredValue.label;
        stateObject["filterValue_{0}".format(column.key)] = filteredValue;
        if(this.props.totalCount > this.state.rows.length){
            this.props.onFilterChange(filteredValue, column);
        }
        else {
            this.setState(stateObject, function () {
                this.checkAndTriggerRecordSetRenderedHandle();
            });
        }


    },

    toggleAllRowsSelection: function () {
        var allRowIdsToToggle = [];
        var me = this;
        var affectedRows = this.state.rows;
        if(!this.allRowsSelected()){
            allRowIdsToToggle = this.state.selectedRowIds.concat(this.getFilteredRows().filter(function (rowInfo) {
                var canSelect = !(typeof rowInfo.data.isSelectable === "function") || rowInfo.data.isSelectable(rowInfo.data) === true;
                return canSelect;
            }).map(function (rowInfo) {
                return rowInfo.identifier;
            }).filter(function(rowId){
                return me.state.selectedRowIds.indexOf(rowId) === -1;
            }));
        }else{
            if(this.props.serverSidePaging && this.props.pagingType == Skilltron.model.PagingType.NUMBERED){
                //for server side paging
                //we should only deselect the ones shown to user
                var rowIdsInPage = this.state.rows.map(function(r){return r.identifier;});
                allRowIdsToToggle = this.state.selectedRowIds.filter(function(rId){
                    return rowIdsInPage.indexOf(rId) === -1;
                });
            }
        }

        this.setState({
            allRowsSelected: !this.allRowsSelected(),
            selectedRowIds: allRowIdsToToggle
        }, function () {
            var selectedRows = [];
            if (allRowIdsToToggle.length > 0) {
                selectedRows = this.state.rows.filter(function (rowInfo) {
                    return allRowIdsToToggle.contains(rowInfo.identifier);
                }, this);
            }
            if(this.props.onRowChecked !== undefined){
                this.props.onRowChecked(selectedRows, affectedRows, this.state.allRowsSelected);
            }
        });
    },

    toggleRowSelectionByCheckbox: function (checked, e, rowId) {
        e.stopPropagation();
        if (!this.props.allowMultiSelect && this.props.onRowSelection !== "undefined") {
            this.toggleRowSelection(rowId, this.props.onRowSelection);
        } else {
            this.toggleRowSelection(rowId);
        }
    },

    toggleRowSelectionByRow: function (e) {
        e.stopPropagation();
        var rowId = parseInt(e.currentTarget.getAttribute("data-rowid"));
        if (!this.state.selectedRowIds.contains(rowId)) {
            this.toggleRowSelection(rowId, this.props.onRowSelection, true);
        } else {
            this.toggleRowSelection(rowId, undefined, true);
        }

    },

    toggleRowSelection: function (rowId, onRowSelection, isRowClick = false) {
        if (onRowSelection === undefined) {
            onRowSelection = Utils.emptyFn;
        }
        var isChecked = false;
        if (this.props.allowMultiSelect) {
            if(!isRowClick || !this.props.disableSelectOnRowClick){
                var i = this.state.selectedRowIds.indexOf(rowId);
                if (i === -1) {
                    this.state.selectedRowIds.push(rowId);
                    isChecked = true;
                } else {
                    this.state.selectedRowIds.splice(i, 1);
                    isChecked = false;
                }
            }
        } else {
            // Incase of single select, ensure the this.state.selectedRowIds list has only rowId and toggle accly
            if (this.state.selectedRowIds.length > 0) {
                var currentSelection = this.state.selectedRowIds[0];
                if (currentSelection === rowId) {
                    this.state.selectedRowIds.splice(0, this.state.selectedRowIds.length);
                    isChecked = false;
                } else {
                    this.state.selectedRowIds.splice(0, this.state.selectedRowIds.length, rowId);
                    isChecked = true;
                }
            } else {
                this.state.selectedRowIds.push(rowId);
                isChecked = true;
            }
        }

        var me = this,
            allRowsSelected = this.state.rows.filter(function(r){
                return me.state.selectedRowIds.indexOf(r.identifier) > -1;
            }).length == this.state.rows.length;

        this.setState({
            selectedRowIds: this.state.selectedRowIds,
            allRowsSelected: allRowsSelected
        }, function () {
            var rowData = this.state.rows.find(function (row, index) {
                return row.identifier === rowId;
            });
            onRowSelection(rowData.data, isChecked);
            if (this.props.onRowChecked !== undefined) {
                var selectedRows = this.state.rows.filter(function (rowInfo) {
                    return this.state.selectedRowIds.contains(rowInfo.identifier);
                }, this);
                this.props.onRowChecked(selectedRows, rowData, isChecked, isRowClick);
            }
        });
    },

    proceedWithSelection: function () {
        var selectedRows = this.state.rows.filter(function (rowInfo) {
            return this.state.selectedRowIds.contains(rowInfo.identifier);
        }, this);
        this.props.onProcessSelection(this.props.allowMultiSelect ? selectedRows : selectedRows[0]);
    },

    getSelectedRows: function () {
        return selectedRows = this.state.rows.filter(function (rowInfo) {
            return this.state.selectedRowIds.contains(rowInfo.identifier);
        }, this);
    },

    clearSelection: function () {
        var me = this;
        this.setState({
            allRowsSelected: false,
            selectedRowIds: []
        }, function(){
            me.props.onClearAllSelection();
        });
    },

    signalSearchInputInteractionCompletion: function () {
        this.checkAndTriggerRecordSetRenderedHandle();
    },

    checkAndTriggerRecordSetRenderedHandle: function () {
        if (this.props.onRecordSetRendered) {
            var renderedRows = [], filteredRows = this.getSortedRows(this.getFilteredRows());
            for (var i = 0; i < filteredRows.length; i++) {
                var rowInfo = filteredRows[i];
                if (this.props.isPagingNeeded) {
                    if (i < this.state.loadedRecordsCount) {
                        renderedRows.push(rowInfo);
                    } else {
                        break;
                    }
                } else {
                    renderedRows.push(rowInfo);
                }
            }
            this.props.onRecordSetRendered(renderedRows, this.state.rows);
        }
    },

    refreshFilterValues: function (rows) {
        var filterValuesObject = this.populateFilterValues({
            rows: rows
        });
        delete filterValuesObject.rows;
        this.setState(filterValuesObject);
    },


    showLoadingSpinner: function () {
        this.setState({loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING})
    },

    removeLoadingSpinner: function () {
        this.setState({loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE})

    },

    showMoreButtons: function (id) {
        var currentRowNumber = this.state.currentRowNumber === id ? null : id;
        this.setState({currentRowNumber:currentRowNumber});
    }

});
