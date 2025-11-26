/**
 * 1. Accepts list of items to display
 * 2. Bring selection to top
 * 3. facet title
 * 4. clear all option
 * 5. show more/less options
 */

import withUniqueId from "../hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

const FilterFacet = React.createClass({
    propTypes: {
        //Title for the filter section
        title: React.PropTypes.string,
        //Number of options to display at once with show more/less button
        optionsToShow: React.PropTypes.number,
        //List of filter options. Option should be structured as:
        // {label: <this is the display text>, value: <unique identifier>}
        options: React.PropTypes.array,
        //Callback to notify selection change. Selected options are passed as parameter
        onSelectionChange: React.PropTypes.func,
        //CSS class for the filter facet container
        ctrCls: React.PropTypes.string,
        titleCtrCls: React.PropTypes.string,
        optionCtrCls: React.PropTypes.string,
        sortByField: React.PropTypes.string,
        getLabel: React.PropTypes.func,
        facetKey: React.PropTypes.string,
        //ENUM Skilltron.model.SortOrder
        sortOrder: React.PropTypes.string,
        additionalInfoToOnSelection:React.PropTypes.any,
        selectedOptions:React.PropTypes.array
    },

    getDefaultProps: function(){
        return {
            title: 'Filter',
            optionsToShow: 5,
            facetKey:"",
            options: [],
            onSelectionChange: Utils.emptyFn,
            ctrCls: "",
            titleCtrCls: "",
            optionCtrCls: "",
            sortByField: "",
            getLabel: function(opt){ return opt.label; },
            sortOrder: Skilltron.model.SortOrder.ASC,
            additionalInfoToOnSelection:"",
            selectedOptions:[]
        };
    },

    getInitialState: function() {
        return {
            selectedOptions: this.props.selectedOptions || []
        };
    },

    handleClearClick: function(){
        this._notifySelectionChange([]);
    },

    componentWillReceiveProps:function(nextProps){
        if(nextProps.selectedOptions.length!==this.props.selectedOptions.length){
            this.setState({
                selectedOptions:nextProps.selectedOptions
            });
        }
    },

    handleOptionClick: function(selectedOption){
        //filter out the selected option if it is there in 
        //the list. If not then add the option to the list
        var selectedOptions = this.state.selectedOptions.filter(function(opt){ return opt.value !== selectedOption.value });
        
        //if both array length are equal it means the option was not
        //part of initial selection
        if(selectedOptions.length === this.state.selectedOptions.length) { 
            selectedOptions.push(selectedOption); 
        }

        this._notifySelectionChange(selectedOptions);
    },

    handleReverseOptionClick: function(opt, e){
        e.stopPropagation && e.stopPropagation();
        this._notifySelectionChange([opt]);
    },

    _notifySelectionChange: function(selectedOptions){
        this.setState({
            selectedOptions: selectedOptions
        }, function(){
            if(this.props.additionalInfoToOnSelection){
                this.props.onSelectionChange(this.state.selectedOptions,this.props.additionalInfoToOnSelection)
            }else{
                this.props.onSelectionChange(this.state.selectedOptions);
            }
        });
    },

    toggleMoreLess: function() {
        this.setState({
            isExpanded: !this.state.isExpanded
        });
    },
    
    getSelectedOptions: function(){
        return this.state.selectedOptions;
    },

    render: function(){
        //return empty if no data
        if(this.props.options.length === 0) return (null);
        
        //pop out selected options to top
        // var selectedOptions = this.state.selectedOptions || [];
        // var fnIgnoreSelected = function(opt){ return !selectedOptions.some(function(selectedOpt){
        //     return selectedOpt.value === opt.value
        // });};
        // var options = selectedOptions.concat(this.props.options.filter(fnIgnoreSelected));
        
        var selectedOptions = this.state.selectedOptions || [];
        var selectedOptionsValues = selectedOptions.map(function(opt){ return opt.value;});
        var options = this.props.options;
        
        //sort options
        if(!!this.props.sortOrder){
            var isSortByFieldANumber = options.filter(function(opt){return !isNaN(opt[this.props.sortByField])}, this).length === options.length;
            options.sort(function(opt1, opt2){
                var val1 = opt1[this.props.sortByField],
                    val2 = opt2[this.props.sortByField];
                if(!isSortByFieldANumber){
                    //Assumption that strings are not created with => new String()
                    val1 = typeof val1 === "string" ? val1.toLowerCase(): val1;
                    val2 = typeof val2 === "string" ? val2.toLowerCase(): val2;
                }
                var sortASCFn = function(a, b){
                    return a < b ? -1 : a > b ? 1 : 0;
                };
                var sortDSCFn = function(a, b){
                    return sortASCFn(a, b) * -1;
                };
                if(this.props.sortOrder === Skilltron.model.SortOrder.ASC){
                    return sortASCFn(val1, val2) || sortASCFn(opt1.label, opt2.label);
                } else {
                    return sortDSCFn(val1, val2) || sortASCFn(opt1.label, opt2.label);
                }
            }.bind(this));
        }

        //clear options button
        var clearOptionRender = '';
        if(this.state.selectedOptions.length > 0)
            clearOptionRender = (
                <span className="clear-all-button" onClick={this.handleClearClick}>{S.getLocaleText("common.clear")}</span>
            );

        //handle expanded or collapsed state
        options = this.state.isExpanded ? options : options.slice(0, this.props.optionsToShow);
        if(this.props.facetKey == "artifactTypes")
        {
            options = options?.map(option => {
                return {
                    ...option,
                  label : S.getLocaleText(`artifactView.artifactViewTypes.${option.label.toLowerCase()}`),
                  };
            })
        }

        //Options listing
        var optionsList = options.map(function(opt){
            var iconCls = selectedOptionsValues.contains(opt.value) ? "icon-filter-checked" : "icon-filter-unchecked",
                filterSelectionCls = selectedOptionsValues.contains(opt.value) ? "active-filter" : "";
            filterSelectionCls += (typeof opt.isSelectable == "undefined" || opt.isSelectable) ? " selectable-filter " : "";
            filterSelectionCls += (selectedOptionsValues.contains(opt.value) && opt?.children ) ? " custom-filter-selector" : "";
            return (
                <div className={"filter-option {0} {1}".format(filterSelectionCls, this.props.optionCtrCls)} key={opt.value}
                    onClick={(typeof opt.isSelectable == "undefined" || opt.isSelectable) ? this.handleOptionClick.bind(this, opt) : Utils.emptyFn}>
                    <AppIcon ctrCls="filter-option-checkbox" iconCls={iconCls}/>
                    <div className={"filter-text"}>
                        {this.props.getLabel(opt)}
                    </div>
                    {
                        (selectedOptionsValues.contains(opt.value) && opt?.children)
                        &&
                        opt.children
                    }
                    {/* <div className={"reverse-filter"}
                        onClick={this.handleReverseOptionClick.bind(this, opt)}>{"(Only)"}</div> */}
                </div>
            );
        }, this);

        var moreLessButton = '';
        if(this.props.options.length > this.props.optionsToShow){
            moreLessButton = (
                <AppButton buttonCls="show-more-button cta-button" buttonLabel={this.state.isExpanded ? S.getLocaleText("common.showLessText"): S.getLocaleText("common.showMoreText")}
                    buttonIconCls="icon-dropdown" clickHandler={this.toggleMoreLess}
                    buttonIconCtrCls={this.state.isExpanded ? "rotate180" : ""}/>
            )
        }

        return (
            <div className={this.props.ctrCls}>
                <div className={"filter-type-heading {0}".format(this.props.titleCtrCls)}>
                    {this.props.title}
                    {selectedOptions.length > 0 ? " ({0})".format(selectedOptions.length) : ""}
                    {clearOptionRender}
                </div>
                {optionsList}
                <div>
                    {moreLessButton}
                </div>
            </div>
        );
    }
});

SkilltronUI.util.FilterFacet = withUniqueId(FilterFacet, "filter-facet-1743651076808");