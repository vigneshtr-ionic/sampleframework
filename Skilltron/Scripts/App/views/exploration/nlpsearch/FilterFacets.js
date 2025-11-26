Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration.nlpsearch");

SkilltronUI.view.exploration.nlpsearch.FilterFacets = React.createClass({
    propTypes: {
        facets: React.PropTypes.array.isRequired,
        onFilterSelection: React.PropTypes.func,
        sortFacetOptions: React.PropTypes.bool,
        selectedFilters: React.PropTypes.object
    },
    getDefaultProps: function(){
        return {
            facets: [],
            onFilterSelection: Utils.emptyFn,
            sortFacetOptions: true,
            selectedFilters: {}
        }
    },
    getInitialState: function(){
        return {

        }
    },
    render: function(){
        var facetsToRender = [];
        var filterConfig = Skilltron.app.SearchHelper.getfilterConfig();
        var facetFields = Object.keys(filterConfig);
        var facets = this.props.facets;
        facets.sort(function(f1, f2){ return facetFields.indexOf(f1.fieldName) - facetFields.indexOf(f2.fieldName)});
        this.props.facets.forEach(function(facet, i){
            if(!filterConfig[facet.fieldName]) { return; }
            var selectedFilter = this.props.selectedFilters[facet.fieldName];
            var selectedFilterOptions = selectedFilter && selectedFilter.titleKey === facet.titleKey ? selectedFilter.options : [];
            var filterOptions = facet.options.concat(selectedFilterOptions.filter(function(selectedOpt) { 
                return facet.options.findIndex(function(opt) {
                    return opt.value === selectedOpt.value;
                }) === -1;
             }).map(function(opt){return { label: opt.label, value: opt.value }; }));
            facetsToRender.push(
                <SkilltronUI.util.FilterFacet
                            key={"{0}_{1}".format(facet.fieldName, facet.titleKey)}
                            ctrCls={filterConfig[facet.fieldName].getCtrCls(facet)}
                            titleCtrCls={filterConfig[facet.fieldName].titleCtrCls}
                            optionCtrCls={filterConfig[facet.fieldName].optionCtrCls}
                            title={filterConfig[facet.fieldName].getTitle(facet.titleKey)}
                            options={filterOptions}
                            facetKey={filterConfig[facet.fieldName].titleKey}
                            selectedOptions={selectedFilterOptions}
                            getLabel={function(opt){
                                if(opt.count){
                                    return "{0} ({1})".format(opt.label, opt.count); 
                                } else {
                                    return "{0}".format(opt.label); 
                                }
                            }}
                            sortByField={this.props.sortFacetOptions ? "count" : ""}
                            sortOrder={this.props.sortFacetOptions ? Skilltron.model.SortOrder.DESC : ""}
                            onSelectionChange={function(opt){ this.props.onFilterSelection(facet.titleKey, facet.fieldName, opt); }.bind(this)}
                        />
            );
        }, this);
        return (
            <div className={"filter-options-container " + this.props.ctrCls}>
                <div className="filter-heading">{S.getLocaleText("exploreView.resultsFilter.heading")}</div>
                {facetsToRender}
            </div>
        );
    }
});
