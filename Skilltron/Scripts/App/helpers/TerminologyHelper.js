Utils.namespace("Skilltron.app");

Skilltron.app.TerminologyHelper = (function () {

    var _initialized = false;
    var _userTerminology = {};
    var _allTerminology = {};
    var TERM_REGEX = /\{(term_\w*)_(.)}/g;

    var TERM_TYPES = [
        "term_program",
        "term_skill_short",
        "term_skill_full",
        "term_module",
        "term_selfpaced_module",
        "term_live_module",
        "term_mooc_module",
        "term_classroom_module",
        "term_buzz",
        "term_skillmaster",
        "term_learner",
        "term_administrator",
        "term_team",
        "term_journey",
        "term_artefact",
        "term_ojt",
        "term_conditional_program",
        "term_conditional_skill",

        // K-12 specific
        "term_course",
        "term_batch",
        "term_lesson",
        "term_topic",
        "term_teacher",
        "term_student"
    ];

    var _getK12TermTypes = function () {
        return [
            "term_program",
            "term_buzz",
            "term_course",
            "term_batch",
            "term_lesson",
            "term_topic",
            "term_teacher",
            "term_student",
            "term_administrator"
        ];
    };

    var _getCorpTermTypes = function () {
        return [
            "term_program",
            "term_buzz",
            "term_skill_short",
            "term_skill_full",
            "term_module",
            "term_selfpaced_module",
            "term_live_module",
            "term_mooc_module",
            "term_classroom_module",
            "term_skillmaster",
            "term_learner",
            "term_administrator",
            "term_team",
            "term_journey",
            "term_artefact",
            "term_ojt"
        ];
    };

    var _init = function (terminologyInfoString, userLocale, getAdditionalTerminologyItems) {
        if (!terminologyInfoString || !userLocale) {
            throw "Skilltron.app.TerminologyHelper.init() called with null/empty value for terminologyInfoString or userLocale.";
        }

        _allTerminology = JSON.parse(terminologyInfoString);
        var terminologyInfoItems = _allTerminology[userLocale];
        if (!terminologyInfoItems) {
            console.warn("Terminology is not available for user locale {0}. Resorting to English...".format(userLocale));
            terminologyInfoItems = _allTerminology["en"];
        }

        const additionalTerminologyItems = getAdditionalTerminologyItems(terminologyInfoItems) || [];
        if (additionalTerminologyItems.length > 0) {
            terminologyInfoItems = terminologyInfoItems.concat(additionalTerminologyItems);
            Object.keys(_allTerminology).forEach(function (terminology) {
                _allTerminology[terminology] = _allTerminology[terminology].concat(additionalTerminologyItems);
            });
        }

        terminologyInfoItems.forEach(function (terminologyInfoItem) {
            _userTerminology[terminologyInfoItem.itemIdentifier] = {
                singularForm: terminologyInfoItem.singularForm,
                pluralForm: terminologyInfoItem.pluralForm
            };
        });
        _initialized = true;
    };

    var _ensureTerminologyExists = function (termType) {
        if (!_initialized) {
            throw "getSingularForm() cannot be called now. Skilltron.app.TerminologyHelper has not been initialized yet!";
        }
        if (!termType || !TERM_TYPES.contains(termType)) {
            throw "{0} is not valid for Term Type".format(termType);
        }
    };

    var _getSingularForm = function (termType) {
        _ensureTerminologyExists(termType);
        return _userTerminology[termType].singularForm;
    };

    var _getPluralForm = function (termType) {
        _ensureTerminologyExists(termType);
        return _userTerminology[termType].pluralForm;
    };

    var _curateTerms = function (text) {
        var curatedText = text.replace(TERM_REGEX, function (match, termType, multiplicity) {
            return multiplicity === "1" ? _getSingularForm(termType) : _getPluralForm(termType);
        });
        return curatedText;
    };

    var _replaceToConditionalTerms = (text) => {    
        return text
          .replace(
            '{term_skill_short_1}',
            '{term_conditional_skill_1}'
          )
          .replace('{term_skill_short_n}', '{term_conditional_skill_n}')
          .replace(
            '{term_program_1}','{term_conditional_program_1}'
          )
          .replace(
            '{term_program_n}',
            '{term_conditional_program_n}'
          );
      };

    return {
        init: _init,
        getAllTerminology: function () {
            return _allTerminology;
        },
        curateTerms: _curateTerms,
        getK12TermTypes: _getK12TermTypes,
        getCorpTermTypes: _getCorpTermTypes,
        replaceToConditionalTerms : _replaceToConditionalTerms
    };

})();

module.exports = Skilltron.app.TerminologyHelper;
