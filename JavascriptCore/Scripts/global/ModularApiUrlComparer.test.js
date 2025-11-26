const isApiMovedtoModularMonolith = require('./ModularApiUrlComparer')


var config = [
    "api/quiz/getAll",
    "api/quiz/{0}/details",
    "api/quiz/GETALL",
    "api/quiz/{0}/details/question/{0}"
]
test('isApiMovedtoModularMonolith: with path which is available in config should return true', () => {
    expect(isApiMovedtoModularMonolith(config, "api/quiz/getAll")).toBe(true)
})
test('isApiMovedtoModularMonolith: with parameterized path should return true', () => {
    expect(isApiMovedtoModularMonolith(config, "api/quiz/1/details")).toBe(true)
})
test('isApiMovedtoModularMonolith: with path which is not available in config should return false', () => {
    expect(isApiMovedtoModularMonolith(config, "api/quiz/export")).toBe(false)
})
test('isApiMovedtoModularMonolith: with multiple paramter path should return true', () => {
    expect(isApiMovedtoModularMonolith(config, "api/quiz/5/details/question/10")).toBe(true)
})
test('isApiMovedtoModularMonolith: no urls available in config should return false', () => {
    config = [];
    expect(isApiMovedtoModularMonolith(config, "api/quiz/getAll")).toBe(false)
})