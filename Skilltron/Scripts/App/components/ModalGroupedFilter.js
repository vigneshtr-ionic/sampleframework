import withUniqueId from "./hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.pendingCourses");

const ModalGroupedFilter=React.createClass({
    propTypes:{
        user:React.PropTypes.object.isRequired,
        userContext:React.PropTypes.number.isRequired,
        onFilterApply:React.PropTypes.func,
        onFilterClose:React.PropTypes.func,
        onFilterUpdate:React.PropTypes.func,
        filterOptions:React.PropTypes.array,
        isFilterApplied:React.PropTypes.bool,
        selectedFilters:React.PropTypes.object,
        ctrCls:React.PropTypes.string,
        filterSections:React.PropTypes.array,
        filterTitle:React.PropTypes.string,
        sortByFieldForSection:React.PropTypes.object,
        maxCountToDisplay: React.PropTypes.number
    },
    getDefaultProps:function(){
        return {
            onFilterApply:Utils.emptyFn,
            onFilterClose:Utils.emptyFn,
            onFilterUpdate:Utils.emptyFn,
            filterOptions:[],
            isFilterApplied:false,
            selectedFilters:{},
            ctrCls:"",
            filterSections:[],
            filterTitle:"",
            sortByFieldForSection:null,
            maxCountToDisplay: 0
        }
    },
    getInitialState:function(){
        return {
            isFilterOpen:false,
            selectedFilters:this.props.selectedFilters
        }
    },
    componentWillReceiveProps:function(nextProps){
        if(this.isNewSelectedFiltersReceived(nextProps,this.props)){
            this.setState({
                selectedFilters:nextProps.selectedFilters
            });
        }
    },
    isNewSelectedFiltersReceived:function(nextProps,currentProps){
        if(Object.keys(nextProps.selectedFilters).length!==Object.keys(currentProps.selectedFilters).length){
            return true;
        }else{
            return JSON.stringify(nextProps.selectedFilters)!==JSON.stringify(currentProps.selectedFilters);
        }
    },
    render:function(){
        if(this.props.filterOptions.length>0){
            var extraButtonCls=this.props.isFilterApplied ? "action-button" : "secondary-button";
            return (
                    <div className={"grouped-modal-filter-ctr {0}".format(this.props.ctrCls)}>
                        {this.props.isFilterApplied ? this.renderCountOfSelectedFilters() : ""}
                        <AppButton buttonCls={"filter-ctr {0}".format(extraButtonCls)} buttonIconCls="icon-filter" clickHandler={this.openFilterOptions} buttonLabel="common.filterButton" />
                        {this.state.isFilterOpen ? this.renderFilterOptions() : ""}
                    </div>
            );
        }else{
            return null;
        }
       
    },
    renderFilterOptions:function(){
        var filterSections=this.props.filterSections.filter(function(section){
            return this.props.filterOptions.some(function(availableOption){
                return availableOption.filterSection===section.sectionId
            });
        },this);
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <div className="filter-options">
                    <div className="filter-options-header">
                        <div className="title">{this.props.filterTitle}</div>
                        <AppButton buttonCls="filter-close action-button" buttonIconCls="corp-close-icon" clickHandler={this.closeFilterOptions} isNewIcon/>
                    </div>
                    <Scrollbars className={"filter-options-container"}>
                        <div className="filter-content">
                            {filterSections.map(function(filterSection){
                                return this.renderFiltersSection(filterSection)
                            },this)}
                        </div>
                    </Scrollbars>
                    <div className="filter-buttons-ctr">
                        <AppButton buttonLabel="common.clear" buttonCls="clear-filter secondary-button" clickHandler={this.clearFilters} disabled={!this.isFiltersSelected()}/>
                        <AppButton buttonLabel="common.apply" buttonCls="filter-apply-btn action-button" clickHandler={this.onFilterApply} />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
            
        );
    },
    renderCountOfSelectedFilters:function(){
        var selectedFilterValues=Object.values(this.state.selectedFilters);
        var totalCount=selectedFilterValues.reduce(function(acc,curr){
            return acc + curr.length;
        },0);
        var maxCountToDisplay = this.props.maxCountToDisplay;

        return totalCount > 0  ? (
            <div className="filter-applied-count">
                {maxCountToDisplay > 0 && maxCountToDisplay < totalCount ? `${maxCountToDisplay}+`: totalCount}
            </div>
        ) : "";
    },
    onFilterApply:function(){
        this.props.onFilterApply();
        this.closeFilterOptions();
    },
    isFiltersSelected:function(){
        return Object.keys(this.state.selectedFilters).length>0;
    },
    closeFilterOptions:function(){
        this.setState({
            isFilterOpen:false
        });
    },
    clearFilters:function(){
        this.setState({
            selectedFilters:{}
        });
        this.props.onFilterUpdate({});
    },
    renderFiltersSection:function(section){
        var options=this.getOptionsOfSection(section.sectionId);
        var currentFilterSection = this.props.filterSections.find(function(filterSection){
            return filterSection.sectionId === section.sectionId
        });
        var sortByField="", sortOrder = Skilltron.model.SortOrder.ASC;
        if (currentFilterSection) {
            sortOrder = currentFilterSection.toNotAllowSort ? "" : sortOrder;
        }
        if(this.props.sortByFieldForSection && this.props.sortByFieldForSection[section.sectionId]){
            sortByField=this.props.sortByFieldForSection[section.sectionId];
        }
        return (
            <div className={"filter-section {0}".format(section.ctrCls)} key={section.sectionId}>
                <div className="filter-section-heading">{section.title}</div>
                <Scrollbars>
                    <SkilltronUI.util.FilterFacet
                        key={section.sectionId}
                        ctrCls={"grouped-filter-ctr"}
                        titleCtrCls={""}
                        optionCtrCls={""}
                        selectedOptions={this.state.selectedFilters[section.sectionId] || []}
                        options={options}
                        onSelectionChange={this.addToSelectedFilters}
                        additionalInfoToOnSelection={section.sectionId}
                        optionsToShow={1000}
                        sortByField={sortByField}
                        sortOrder={sortOrder}
                    />
                </Scrollbars>
            </div>

        )
    },
    getOptionsOfSection:function(sectionId){
        var filterSections=this.getFilterSections();
        var options=filterSections[sectionId];
        var transformedOptions=options.map(function(option){
            var label=option.filterCount ? "{0} ({1})".format(option.filterName,option.filterCount) : option.filterName;
            var isSelectable = option.isSelectable === false ? false : true;
            var toReturn= {
                isSelectable:isSelectable,
                label:label,
                value:option.filterValueId,
            }
            if(option?.children){
                toReturn.children=option.children;
            }
            return toReturn;
        });
        return transformedOptions;

    },
    addToSelectedFilters:function(selectedFilters,sectionId){
        var newSelectedFilters=Object.assign({},this.state.selectedFilters);
        if(selectedFilters.length>0){
            newSelectedFilters[sectionId]=selectedFilters;
        }else{
            delete newSelectedFilters[sectionId];
        }
        this.setState({
            selectedFilters:newSelectedFilters
        });
        this.props.onFilterUpdate(newSelectedFilters);
    },
    getFilterSections:function(){
        var sections={};
        var newFilterOptions=[].concat(this.props.filterOptions);
        newFilterOptions.forEach(function(option){
            if(!sections[option.filterSection]){
                sections[option.filterSection]=[];
                sections[option.filterSection].push(option);
            }else{
                sections[option.filterSection].push(option);
            }
        });
       
        return sections;
    },
    openFilterOptions:function(){
        this.setState(function(state){
            return {
                isFilterOpen:!state.isFilterOpen
            }
        });
    }
});

SkilltronUI.util.ModalGroupedFilter = withUniqueId(ModalGroupedFilter, "modal-group-filter-1743651076807");